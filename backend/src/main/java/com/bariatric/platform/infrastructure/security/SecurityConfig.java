package com.bariatric.platform.infrastructure.security;

import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.data.redis.core.RedisTemplate;
import org.springframework.http.HttpMethod;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.config.annotation.authentication.configuration.AuthenticationConfiguration;
import org.springframework.security.config.annotation.method.configuration.EnableMethodSecurity;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;
import org.springframework.security.web.authentication.UsernamePasswordAuthenticationFilter;
import org.springframework.web.cors.CorsConfiguration;
import org.springframework.web.cors.CorsConfigurationSource;
import org.springframework.web.cors.UrlBasedCorsConfigurationSource;

import java.util.List;

/**
 * Spring Security configuration for the bariatric platform.
 *
 * <p>Security principles:
 * <ul>
 *   <li>Stateless JWT authentication — no server-side session state</li>
 *   <li>RS256 token validation before any business logic</li>
 *   <li>Method-level RBAC with @PreAuthorize annotations</li>
 *   <li>Strict CORS configuration (no wildcard origins in production)</li>
 *   <li>Rate limiting as the outermost filter layer</li>
 * </ul>
 *
 * // SECURITY: STATELESS session — no JSESSIONID cookies issued
 * // SECURITY: BCrypt cost factor 12 for password hashing
 * // COMPLIANCE: HIPAA 45 CFR §164.312(d) - Authentication via JWT
 */
@Configuration
@EnableWebSecurity
@EnableMethodSecurity(prePostEnabled = true)
public class SecurityConfig {

    private final JwtTokenProvider jwtTokenProvider;
    private final RedisTemplate<String, String> redisTemplate;

    public SecurityConfig(JwtTokenProvider jwtTokenProvider,
                           RedisTemplate<String, String> redisTemplate) {
        this.jwtTokenProvider = jwtTokenProvider;
        this.redisTemplate = redisTemplate;
    }

    /**
     * Configures the main security filter chain.
     *
     * <p>Filter execution order:
     * <ol>
     *   <li>RateLimitingFilter — throttles abusive clients before JWT parsing</li>
     *   <li>JwtAuthenticationFilter — validates token, sets SecurityContext</li>
     *   <li>TenantContextFilter — populates TenantContextHolder from JWT claim</li>
     * </ol>
     */
    @Bean
    public SecurityFilterChain securityFilterChain(HttpSecurity http) throws Exception {
        http
            // SECURITY: Disable CSRF — stateless API, CSRF not applicable
            .csrf(csrf -> csrf.disable())

            // SECURITY: STATELESS — no HTTP sessions
            .sessionManagement(session ->
                    session.sessionCreationPolicy(SessionCreationPolicy.STATELESS))

            // CORS configuration
            .cors(cors -> cors.configurationSource(corsConfigurationSource()))

            // Authorization rules
            .authorizeHttpRequests(auth -> auth
                    // Public endpoints
                    .requestMatchers("/api/v1/auth/**").permitAll()
                    .requestMatchers("/actuator/health").permitAll()
                    .requestMatchers("/actuator/prometheus").permitAll()
                    .requestMatchers("/fhir/**").hasAnyRole("DOCTOR", "ADMIN")

                    // Patient endpoints
                    .requestMatchers(HttpMethod.GET,  "/api/v1/patients").hasAnyRole("DOCTOR", "ADMIN")
                    .requestMatchers(HttpMethod.POST, "/api/v1/patients").hasAnyRole("DOCTOR", "ADMIN")
                    // PATIENT self-service — /me must come before the wildcard rule
                    .requestMatchers(HttpMethod.GET, "/api/v1/patients/me").hasRole("PATIENT")
                    .requestMatchers(HttpMethod.GET, "/api/v1/patients/**").hasAnyRole("DOCTOR", "ADMIN", "PATIENT")

                    // Surgery endpoints
                    .requestMatchers("/api/v1/surgeries/**").hasAnyRole("DOCTOR", "ADMIN")

                    // Clinical records
                    .requestMatchers("/api/v1/patients/*/records/**").hasAnyRole("DOCTOR", "ADMIN")

                    // Admin-only endpoints
                    .requestMatchers("/api/v1/admin/**").hasRole("ADMIN")

                    // Notification endpoints — accessible to all authenticated roles
                    .requestMatchers("/api/v1/notifications/**").hasAnyRole("PATIENT", "DOCTOR", "ADMIN")

                    // All other endpoints require authentication
                    .anyRequest().authenticated()
            )

            // Security headers
            .headers(headers -> headers
                    .frameOptions(fo -> fo.deny())
                    .contentTypeOptions(cto -> {})
                    .httpStrictTransportSecurity(hsts -> hsts
                            .maxAgeInSeconds(31536000)
                            .includeSubDomains(true))
            )

            // Exception handling — return 401/403 in JSON format
            .exceptionHandling(ex -> ex
                    .authenticationEntryPoint((request, response, authException) -> {
                        response.setStatus(401);
                        response.setContentType("application/problem+json");
                        response.getWriter().write(
                                "{\"type\":\"about:blank\",\"title\":\"Unauthorized\","
                                + "\"status\":401,\"detail\":\"Authentication required\"}");
                    })
                    .accessDeniedHandler((request, response, accessDeniedException) -> {
                        response.setStatus(403);
                        response.setContentType("application/problem+json");
                        response.getWriter().write(
                                "{\"type\":\"about:blank\",\"title\":\"Forbidden\","
                                + "\"status\":403,\"detail\":\"Insufficient permissions\"}");
                    })
            );

        // Register filters in correct order
        http.addFilterBefore(new RateLimitingFilter(redisTemplate),
                UsernamePasswordAuthenticationFilter.class);
        http.addFilterBefore(new JwtAuthenticationFilter(jwtTokenProvider),
                UsernamePasswordAuthenticationFilter.class);
        http.addFilterAfter(new TenantContextFilter(jwtTokenProvider),
                JwtAuthenticationFilter.class);

        return http.build();
    }

    /**
     * BCrypt password encoder with cost factor 12.
     * // SECURITY: Cost factor 12 provides ~250ms hash time, balancing security and UX
     */
    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder(12);
    }

    /**
     * AuthenticationManager bean for use in AuthController.
     */
    @Bean
    public AuthenticationManager authenticationManager(AuthenticationConfiguration config)
            throws Exception {
        return config.getAuthenticationManager();
    }

    /**
     * CORS configuration — restricts cross-origin requests in production.
     * // SECURITY: Wildcard origins are NEVER acceptable in production
     */
    @Bean
    public CorsConfigurationSource corsConfigurationSource() {
        CorsConfiguration config = new CorsConfiguration();
        // TODO: In production, replace with specific allowed origins from configuration
        config.setAllowedOriginPatterns(List.of("https://*.bariatric-platform.com"));
        config.setAllowedMethods(List.of("GET", "POST", "PUT", "PATCH", "DELETE", "OPTIONS"));
        config.setAllowedHeaders(List.of("Authorization", "Content-Type", "X-Request-ID", "X-Tenant-ID"));
        config.setExposedHeaders(List.of("X-Request-ID"));
        config.setAllowCredentials(false); // No cookies — JWT only
        config.setMaxAge(3600L);

        UrlBasedCorsConfigurationSource source = new UrlBasedCorsConfigurationSource();
        source.registerCorsConfiguration("/api/**", config);
        return source;
    }
}
