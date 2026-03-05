package com.bariatric.platform.infrastructure.notification;

import com.bariatric.platform.domain.model.notification.InAppNotification;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.NotificationPort;
import com.bariatric.platform.infrastructure.persistence.repo.UserJpaRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.stereotype.Component;

import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Infrastructure adapter implementing {@link NotificationPort} via JdbcTemplate
 * for persistence and optional SMTP for email delivery.
 *
 * <p>JdbcTemplate is used instead of JPA to keep the notifications table as a
 * simple append-only log without ORM overhead. The RLS policy on the notifications
 * table ({@code app.current_tenant}) is set by the connection wrapper in
 * {@code RlsDataSourceConfig} before each query.
 *
 * <p>Email delivery is delegated to {@link NotificationEmailService} and runs
 * asynchronously — SMTP failures must never prevent the database INSERT from succeeding.
 *
 * // SECURITY: No PHI stored in notification rows; only reference IDs and generic titles
 * // COMPLIANCE: HIPAA 45 CFR §164.312(b) — Audit controls: each notification INSERT
 *               creates an immutable audit record of the communication event
 */
@Component
public class NotificationAdapter implements NotificationPort {

    private static final Logger log = LoggerFactory.getLogger(NotificationAdapter.class);

    private final JdbcTemplate jdbcTemplate;
    private final UserJpaRepository userRepository;
    private final NotificationEmailService emailService;

    @Value("${spring.mail.from:noreply@bariatric-platform.com}")
    private String fromEmail;

    public NotificationAdapter(JdbcTemplate jdbcTemplate,
                                UserJpaRepository userRepository,
                                NotificationEmailService emailService) {
        this.jdbcTemplate = jdbcTemplate;
        this.userRepository = userRepository;
        this.emailService = emailService;
    }

    /**
     * {@inheritDoc}
     *
     * <p>Persists the notification row via JDBC INSERT, then asynchronously attempts
     * to send an email to the user's registered address. Email failure is non-fatal.
     */
    @Override
    public void notify(UUID userId, TenantId tenantId, String title, String body,
                       String notificationType, UUID referenceId, String referenceType) {
        // Persist in-app notification row
        try {
            jdbcTemplate.update(
                    """
                    INSERT INTO notifications
                        (id, user_id, clinical_center_id, title, body,
                         notification_type, reference_id, reference_type)
                    VALUES
                        (gen_random_uuid(), ?::uuid, ?::uuid, ?, ?, ?, ?::uuid, ?)
                    """,
                    userId.toString(),
                    tenantId.value().toString(),
                    title,
                    body,
                    notificationType,
                    referenceId != null ? referenceId.toString() : null,
                    referenceType
            );
            log.info("Notification persisted: type={}, userId={}", notificationType, userId);
        } catch (Exception e) {
            // Log but do not propagate — notification failure must not break the business operation
            log.error("Failed to persist notification for userId={}: {}", userId, e.getMessage());
            return;
        }

        // Attempt email delivery asynchronously — failure is non-fatal
        try {
            userRepository.findById(userId).ifPresent(user -> {
                // Use email column if available, fall back to username (which is also email)
                String userEmail = user.getUsername();
                if (userEmail != null && userEmail.contains("@")) {
                    emailService.sendEmail(userEmail, title, body);
                }
            });
        } catch (Exception e) {
            // COMPLIANCE: HIPAA — do not log user identity in error messages
            log.warn("Could not initiate email notification (non-fatal): {}", e.getMessage());
        }
    }

    /**
     * {@inheritDoc}
     *
     * <p>Uses JDBC to query the notifications table. The RLS policy on the table
     * ensures the clinical_center_id filter is enforced at the database level as well,
     * providing defense-in-depth beyond the application-level filter in this query.
     */
    @Override
    public List<InAppNotification> findByUser(UUID userId, TenantId tenantId, int limit) {
        return jdbcTemplate.query(
                """
                SELECT id, user_id, clinical_center_id, title, body,
                       notification_type, reference_id, reference_type,
                       is_read, created_at
                FROM notifications
                WHERE user_id = ?::uuid
                  AND clinical_center_id = ?::uuid
                ORDER BY created_at DESC
                LIMIT ?
                """,
                this::mapRow,
                userId.toString(),
                tenantId.value().toString(),
                limit
        );
    }

    /**
     * {@inheritDoc}
     *
     * <p>The user_id constraint in the WHERE clause prevents users from marking
     * other users' notifications as read (broken-object-level authorization guard).
     */
    @Override
    public void markAsRead(UUID notificationId, UUID userId) {
        jdbcTemplate.update(
                "UPDATE notifications SET is_read = TRUE WHERE id = ?::uuid AND user_id = ?::uuid",
                notificationId.toString(),
                userId.toString()
        );
    }

    /**
     * {@inheritDoc}
     */
    @Override
    public int countUnread(UUID userId, TenantId tenantId) {
        Integer count = jdbcTemplate.queryForObject(
                """
                SELECT COUNT(*)
                FROM notifications
                WHERE user_id = ?::uuid
                  AND clinical_center_id = ?::uuid
                  AND is_read = FALSE
                """,
                Integer.class,
                userId.toString(),
                tenantId.value().toString()
        );
        return count != null ? count : 0;
    }

    private InAppNotification mapRow(ResultSet rs, int rowNum) throws SQLException {
        String refIdStr = rs.getString("reference_id");
        UUID referenceId = refIdStr != null ? UUID.fromString(refIdStr) : null;

        return new InAppNotification(
                UUID.fromString(rs.getString("id")),
                UUID.fromString(rs.getString("user_id")),
                TenantId.of(UUID.fromString(rs.getString("clinical_center_id"))),
                rs.getString("title"),
                rs.getString("body"),
                rs.getString("notification_type"),
                referenceId,
                rs.getString("reference_type"),
                rs.getBoolean("is_read"),
                rs.getTimestamp("created_at").toInstant()
        );
    }
}
