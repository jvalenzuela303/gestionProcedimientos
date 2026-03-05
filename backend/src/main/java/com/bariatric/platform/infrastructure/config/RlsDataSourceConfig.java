package com.bariatric.platform.infrastructure.config;

import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.BeansException;
import org.springframework.beans.factory.config.BeanPostProcessor;
import org.springframework.context.annotation.Configuration;
import org.springframework.jdbc.datasource.DelegatingDataSource;

import javax.sql.DataSource;
import java.lang.reflect.InvocationHandler;
import java.lang.reflect.Method;
import java.lang.reflect.Proxy;
import java.sql.Connection;
import java.sql.SQLException;
import java.sql.Statement;

/**
 * BeanPostProcessor that wraps the auto-configured HikariCP {@link DataSource} with
 * an RLS-aware decorator, ensuring that every JDBC connection checked out of the pool
 * carries the correct PostgreSQL session variable {@code app.current_tenant} before
 * any SQL reaches the database engine.
 *
 * <h2>Clinical Rationale</h2>
 * PostgreSQL Row Level Security (RLS) policies on all tenant-scoped tables evaluate
 * {@code current_setting('app.current_tenant', TRUE)::UUID} against the
 * {@code clinical_center_id} column. The application user {@code bariatric_app} does
 * NOT have {@code BYPASSRLS}, so every query on a protected table is silently filtered
 * to the rows whose {@code clinical_center_id} matches the session variable. Without
 * this wrapper, a connection recycled from the pool would carry the previous request's
 * tenant ID, potentially exposing another clinical center's patient data — a critical
 * HIPAA violation.
 *
 * <h2>Implementation Strategy</h2>
 * <ol>
 *   <li>This class implements {@link BeanPostProcessor} and intercepts the Spring
 *       auto-configured bean named {@code "dataSource"} (HikariCP) after it is
 *       initialized.</li>
 *   <li>It wraps it in an {@link RlsConnectionWrapper}, which overrides
 *       {@link DataSource#getConnection()} to execute {@code SET app.current_tenant}
 *       immediately after checkout, before returning the connection to the caller.</li>
 *   <li>A JDK dynamic proxy intercepts the {@link Connection#close()} call to reset
 *       the variable to the nil UUID before the connection returns to the pool,
 *       eliminating any risk of tenant context leakage between requests.</li>
 * </ol>
 *
 * <h2>Why SET, not SET LOCAL</h2>
 * {@code SET LOCAL} only persists for the duration of the current transaction and is
 * rolled back at commit/rollback. Many read operations run outside explicit transactions,
 * and Hibernate's auto-commit mode would silently clear the variable. {@code SET}
 * persists for the entire session (connection lifetime from the pool's perspective),
 * which is exactly what RLS evaluation needs.
 *
 * // SECURITY: This class is the single enforcement point for PostgreSQL RLS in the
 * //   application layer. Any modification here directly affects multi-tenant isolation.
 * // COMPLIANCE: HIPAA 45 CFR §164.312(a)(1) - Access control: RLS ensures that the
 * //   database engine itself enforces tenant isolation, providing defense-in-depth
 * //   beyond the application-layer TenantContextHolder checks.
 */
@Configuration
public class RlsDataSourceConfig implements BeanPostProcessor {

    /**
     * Nil UUID used when no tenant context is set (unauthenticated requests, health
     * checks, Flyway migrations). PostgreSQL RLS policies cast this to UUID — it will
     * match no {@code clinical_center_id} row, so unauthenticated requests see zero
     * tenant-scoped data, which is the correct secure default.
     */
    static final String NIL_TENANT_UUID = "00000000-0000-0000-0000-000000000000";

    /**
     * The Spring bean name of the auto-configured HikariCP DataSource that we want to
     * wrap. Spring Boot registers it under this exact name via
     * {@code DataSourceAutoConfiguration}.
     */
    private static final String HIKARI_BEAN_NAME = "dataSource";

    /**
     * Intercepts the auto-configured {@code dataSource} bean after Spring initializes
     * it and replaces it with an {@link RlsConnectionWrapper}. All other beans are
     * returned unchanged.
     *
     * <p>This approach avoids circular dependency problems that arise when a
     * {@code @Bean} method declares a {@link DataSource} parameter while
     * {@code EntityManagerFactory} also depends on the same {@link DataSource}.
     *
     * @param bean     the fully initialized Spring bean
     * @param beanName the name under which the bean is registered
     * @return the original bean, or its RLS-aware wrapper if it is the HikariCP DataSource
     * @throws BeansException never thrown by this implementation
     */
    @Override
    public Object postProcessAfterInitialization(Object bean, String beanName)
            throws BeansException {

        if (bean instanceof DataSource dataSource
                && HIKARI_BEAN_NAME.equals(beanName)
                && !(bean instanceof RlsConnectionWrapper)) {

            return new RlsConnectionWrapper(dataSource);
        }
        return bean;
    }

    // -------------------------------------------------------------------------
    // Inner classes
    // -------------------------------------------------------------------------

    /**
     * {@link DelegatingDataSource} that decorates every {@link Connection} checked out
     * of the underlying HikariCP pool with RLS tenant context.
     *
     * <p>Two invariants are maintained on every connection lifecycle:
     * <ol>
     *   <li><strong>On checkout</strong>: {@code SET app.current_tenant = '<uuid>'}
     *       is executed immediately, before the connection is handed to any caller.</li>
     *   <li><strong>On return</strong>: {@code SET app.current_tenant = '<nilUuid>'}
     *       is executed inside the proxied {@link Connection#close()}, before the
     *       underlying connection is returned to the Hikari pool.</li>
     * </ol>
     *
     * // SECURITY: Never log the actual tenant UUID at DEBUG level in production —
     * //   it could correlate requests across log aggregation systems.
     */
    static final class RlsConnectionWrapper extends DelegatingDataSource {

        private static final Logger log = LoggerFactory.getLogger(RlsConnectionWrapper.class);

        /**
         * Constructs the wrapper around the given underlying DataSource.
         *
         * @param targetDataSource the HikariCP DataSource to delegate to; must not be null
         */
        RlsConnectionWrapper(DataSource targetDataSource) {
            super(targetDataSource);
        }

        /**
         * Obtains a connection from the underlying pool, immediately sets the PostgreSQL
         * session variable {@code app.current_tenant} to the UUID held in
         * {@link TenantContextHolder}, and returns a proxied {@link Connection} whose
         * {@code close()} method resets the variable before pool return.
         *
         * <p>If {@link TenantContextHolder#getCurrentTenant()} returns {@code null}
         * (unauthenticated context — health checks, actuator, Flyway), the nil UUID
         * {@value RlsDataSourceConfig#NIL_TENANT_UUID} is used. This causes RLS to
         * suppress all tenant-scoped rows, which is the correct secure default.
         *
         * @return a proxied {@link Connection} with RLS context applied
         * @throws SQLException if the pool cannot supply a connection or if the
         *                       {@code SET} statement fails
         */
        @Override
        public Connection getConnection() throws SQLException {
            Connection rawConnection = obtainTargetDataSource().getConnection();
            String tenantId = resolveTenantId();
            applyTenantToSession(rawConnection, tenantId);
            return buildResetOnCloseProxy(rawConnection);
        }

        /**
         * Obtains a connection from the underlying pool using explicit credentials,
         * applies the RLS tenant variable, and wraps it identically to the no-arg
         * variant. Hikari generally ignores the credentials in favour of its own pool
         * user, but the override is required for API completeness.
         *
         * @param username the database username (typically ignored by HikariCP)
         * @param password the database password (typically ignored by HikariCP)
         * @return a proxied {@link Connection} with RLS context applied
         * @throws SQLException if the pool cannot supply a connection or if the
         *                       {@code SET} statement fails
         */
        @Override
        public Connection getConnection(String username, String password) throws SQLException {
            Connection rawConnection = obtainTargetDataSource().getConnection(username, password);
            String tenantId = resolveTenantId();
            applyTenantToSession(rawConnection, tenantId);
            return buildResetOnCloseProxy(rawConnection);
        }

        // ------------------------------------------------------------------
        // Private helpers
        // ------------------------------------------------------------------

        /**
         * Reads the current tenant from {@link TenantContextHolder}. Falls back to
         * {@value RlsDataSourceConfig#NIL_TENANT_UUID} when no tenant context exists
         * (public endpoints, Flyway startup, actuator health probes).
         *
         * @return a non-null UUID string safe for injection into a SQL {@code SET} statement
         */
        private static String resolveTenantId() {
            TenantId tenant = TenantContextHolder.getCurrentTenant();
            if (tenant == null) {
                return NIL_TENANT_UUID;
            }
            // TenantId.value() returns a UUID — toString() is safe for SQL injection
            // because UUID.toString() only produces hex digits and hyphens.
            return tenant.value().toString();
        }

        /**
         * Executes {@code SET app.current_tenant = '<uuid>'} on the supplied connection.
         *
         * <p>The SQL is built via {@link String#format(String, Object...)} rather than
         * a PreparedStatement because {@code SET} is a session-control command, not a
         * DML statement, and JDBC drivers do not support parameterised {@code SET}
         * syntax. The UUID value is safe against injection because {@link UUID#toString()}
         * is constrained to {@code [0-9a-f-]} characters only.
         *
         * // SECURITY: UUID.toString() output is structurally constrained to hex digits
         * //   and hyphens — no SQL metacharacters possible. Do not change to string
         * //   interpolation of user-supplied data without additional validation.
         *
         * @param connection the raw JDBC connection on which to set the variable
         * @param tenantId   the UUID string to assign to {@code app.current_tenant}
         * @throws SQLException if statement execution fails
         */
        private static void applyTenantToSession(Connection connection, String tenantId)
                throws SQLException {

            // Use a try-with-resources Statement so it is always closed even on failure.
            // The connection itself is NOT closed here — it will be returned to the pool
            // via the proxy's close() method.
            try (Statement stmt = connection.createStatement()) {
                stmt.execute("SET app.current_tenant = '" + tenantId + "'");
            }
            log.debug("RLS: SET app.current_tenant on connection for tenant context");
        }

        /**
         * Resets {@code app.current_tenant} to the nil UUID on the raw connection.
         * Called inside the proxy's {@link Connection#close()} implementation, before
         * delegating to the real {@code close()} so that the connection is clean when
         * Hikari recycles it for the next request.
         *
         * <p>Failures here are logged as warnings but do NOT propagate — if the reset
         * fails the connection is still closed and removed from active use, so the
         * worst case is that Hikari evicts a broken connection rather than recycling it.
         *
         * // SECURITY: Failure to reset means the next request might inherit a stale
         * //   tenant ID. On reset failure we log WARN — Hikari's connection validation
         * //   (keepAliveTime / connectionTestQuery) will detect a broken connection
         * //   and evict it from the pool on its next health check cycle.
         *
         * @param connection the raw underlying connection to reset
         */
        private static void resetTenantOnSession(Connection connection) {
            try (Statement stmt = connection.createStatement()) {
                stmt.execute("SET app.current_tenant = '" + NIL_TENANT_UUID + "'");
            } catch (SQLException ex) {
                // SECURITY: Log at WARN — do not re-throw. The connection will be
                // returned to the pool; Hikari may evict it on the next validation cycle.
                log.warn(
                        "RLS: Failed to reset app.current_tenant before returning connection "
                        + "to pool — connection may be evicted by HikariCP health check. "
                        + "Error: {}",
                        ex.getMessage());
            }
        }

        /**
         * Wraps the supplied {@link Connection} in a JDK dynamic proxy that overrides
         * {@link Connection#close()} to reset the RLS session variable before delegating
         * to the real {@code close()} call.
         *
         * <p>All other {@link Connection} methods are forwarded transparently to the
         * underlying connection via the {@link InvocationHandler}, preserving HikariCP's
         * internal connection-tracking and statement-caching behaviour.
         *
         * @param rawConnection the physical (or Hikari-wrapped) connection to proxy
         * @return a {@link Connection} proxy with reset-on-close semantics
         */
        private static Connection buildResetOnCloseProxy(Connection rawConnection) {
            // SECURITY: We proxy the Connection interface only — no casting to
            // HikariProxyConnection or any vendor-specific class, keeping this
            // adapter portable across connection pool implementations.
            InvocationHandler handler = new RlsResetInvocationHandler(rawConnection);

            return (Connection) Proxy.newProxyInstance(
                    RlsConnectionWrapper.class.getClassLoader(),
                    new Class<?>[] {Connection.class},
                    handler);
        }
    }

    // -------------------------------------------------------------------------

    /**
     * JDK {@link InvocationHandler} that intercepts {@link Connection#close()} on the
     * proxied connection to reset the PostgreSQL session variable
     * {@code app.current_tenant} before the connection is returned to the HikariCP pool.
     *
     * <p>All other method calls are forwarded directly to the underlying
     * {@link Connection} without modification.
     *
     * // COMPLIANCE: HIPAA 45 CFR §164.312(b) - Audit controls: by resetting the
     * //   variable on close we ensure that every SQL statement executed on a recycled
     * //   connection is attributed to the correct tenant, preserving the audit trail
     * //   integrity enforced by PostgreSQL RLS.
     */
    private static final class RlsResetInvocationHandler implements InvocationHandler {

        private static final String CLOSE_METHOD = "close";
        private static final String IS_CLOSED_METHOD = "isClosed";
        private static final String UNWRAP_METHOD = "unwrap";
        private static final String IS_WRAPPER_FOR_METHOD = "isWrapperFor";

        private final Connection delegate;

        /**
         * @param delegate the real JDBC connection (Hikari proxy or physical connection)
         */
        RlsResetInvocationHandler(Connection delegate) {
            this.delegate = delegate;
        }

        /**
         * Dispatches method invocations on the proxied {@link Connection}.
         *
         * <ul>
         *   <li>{@code close()} — resets {@code app.current_tenant} to the nil UUID,
         *       then closes the underlying connection (returning it to Hikari's pool).</li>
         *   <li>{@code unwrap(Class)} / {@code isWrapperFor(Class)} — handled locally
         *       so that callers (e.g., Hibernate) can unwrap to the real connection type
         *       without hitting the proxy's dispatch overhead.</li>
         *   <li>All other methods — forwarded verbatim to the delegate.</li>
         * </ul>
         *
         * @param proxy  the proxy instance (not used directly)
         * @param method the reflected method being called
         * @param args   the method arguments
         * @return the result of the delegated method call
         * @throws Throwable any exception thrown by the delegate method
         */
        @Override
        public Object invoke(Object proxy, Method method, Object[] args) throws Throwable {

            return switch (method.getName()) {

                case CLOSE_METHOD -> {
                    // Reset tenant before returning connection to Hikari pool.
                    RlsConnectionWrapper.resetTenantOnSession(delegate);
                    delegate.close();
                    yield null; // close() returns void
                }

                case IS_CLOSED_METHOD ->
                    // Delegate directly — Hikari tracks close state internally.
                    delegate.isClosed();

                case UNWRAP_METHOD -> {
                    // Allow callers to unwrap to the underlying type (e.g., PGConnection).
                    // SECURITY: Unwrapping bypasses our proxy, so the caller gets a
                    // connection without reset-on-close semantics. This is acceptable
                    // because Hibernate's internal unwrapping is for feature detection
                    // (array types, advisory locks) and does not hold the connection open.
                    @SuppressWarnings("unchecked")
                    Class<?> targetType = (Class<?>) args[0];
                    if (targetType.isAssignableFrom(delegate.getClass())) {
                        yield delegate;
                    }
                    yield delegate.unwrap(targetType);
                }

                case IS_WRAPPER_FOR_METHOD -> {
                    @SuppressWarnings("unchecked")
                    Class<?> targetType = (Class<?>) args[0];
                    yield targetType.isAssignableFrom(delegate.getClass())
                            || delegate.isWrapperFor(targetType);
                }

                default ->
                    // All other Connection methods (createStatement, prepareStatement,
                    // setAutoCommit, commit, rollback, etc.) are forwarded transparently.
                    method.invoke(delegate, args);
            };
        }
    }
}
