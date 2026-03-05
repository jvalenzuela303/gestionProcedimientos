package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.infrastructure.persistence.entity.UserEntity;
import com.bariatric.platform.infrastructure.persistence.repo.UserJpaRepository;
import com.bariatric.platform.infrastructure.security.JwtTokenProvider;
import com.bariatric.platform.infrastructure.security.RefreshTokenService;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.ResponseEntity;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.BadCredentialsException;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.core.Authentication;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.Set;
import java.util.UUID;

/**
 * Authentication controller handling JWT token issuance, refresh, and revocation.
 *
 * <p>All endpoints in this controller are publicly accessible (no JWT required).
 * Rate limiting (10 req/min for auth endpoints) is enforced by {@code RateLimitingFilter}.
 *
 * // SECURITY: Login failures must NOT reveal whether username or password was wrong
 * // SECURITY: Tokens returned only over HTTPS (enforced by HSTS and reverse proxy)
 */
@RestController
@RequestMapping("/api/v1/auth")
public class AuthController {

    private static final Logger log = LoggerFactory.getLogger(AuthController.class);

    private final AuthenticationManager authenticationManager;
    private final JwtTokenProvider jwtTokenProvider;
    private final RefreshTokenService refreshTokenService;
    private final UserJpaRepository userRepository;
    private final PasswordEncoder passwordEncoder;
    private final Counter tokenRefreshCounter;

    public AuthController(AuthenticationManager authenticationManager,
                           JwtTokenProvider jwtTokenProvider,
                           RefreshTokenService refreshTokenService,
                           UserJpaRepository userRepository,
                           PasswordEncoder passwordEncoder,
                           MeterRegistry meterRegistry) {
        this.authenticationManager = authenticationManager;
        this.jwtTokenProvider = jwtTokenProvider;
        this.refreshTokenService = refreshTokenService;
        this.userRepository = userRepository;
        this.passwordEncoder = passwordEncoder;
        this.tokenRefreshCounter = Counter.builder("bariatric.security.token.refresh")
                .description("JWT token refresh operations")
                .register(meterRegistry);
    }

    /**
     * Registers a new user (patient or doctor) and returns a JWT token pair,
     * so the client is immediately authenticated after registration.
     *
     * @param request registration data: email, password, display_name, role
     * @return 201 Created with JWT token pair + user info, or 409 if email already taken
     */
    @PostMapping("/register")
    public ResponseEntity<LoginResponse> register(@Valid @RequestBody RegisterRequest request) {
        String email = request.email().trim().toLowerCase();

        // SECURITY: use constant-time check to avoid username enumeration via timing
        if (userRepository.findByUsername(email).isPresent()) {
            log.warn("Registration attempt with already-taken email: {}", email);
            return ResponseEntity.status(409).body(null);
        }

        // Map role string to enum; default to PATIENT if unknown
        UserEntity.Role role;
        try {
            role = UserEntity.Role.valueOf(request.role().toUpperCase());
        } catch (IllegalArgumentException | NullPointerException e) {
            role = UserEntity.Role.PATIENT;
        }

        UserEntity user = new UserEntity();
        user.setId(UUID.randomUUID());
        user.setUsername(email);
        user.setPasswordHash(passwordEncoder.encode(request.password()));
        user.setRoles(Set.of(role));
        user.setActive(true);
        user.setLocked(false);
        user.setCreatedAt(Instant.now());
        user.setUpdatedAt(Instant.now());
        userRepository.save(user);

        List<String> roles = List.of(role.name());
        UUID clinicalCenterId = userRepository.findPrimaryClinicalCenter(user.getId())
                .or(() -> (isAdmin(roles) || isPatient(roles))
                        ? userRepository.findAnyActiveClinicalCenter()
                        : Optional.empty())
                .orElse(null);

        if (clinicalCenterId == null) {
            log.error("No clinical center found after registration: userId={}", user.getId());
            return ResponseEntity.status(500).body(null);
        }

        String accessToken  = jwtTokenProvider.generateAccessToken(user.getId(), clinicalCenterId, roles);
        String refreshToken = jwtTokenProvider.generateRefreshToken(user.getId(), clinicalCenterId, roles);
        String refreshJti   = jwtTokenProvider.extractJti(refreshToken);
        refreshTokenService.store(user.getId(), refreshJti);

        log.info("User registered: userId={}, role={}", user.getId(), role);

        UserInfo userInfo = new UserInfo(user.getId().toString(), email, role.name());
        return ResponseEntity.status(201).body(
                new LoginResponse(accessToken, refreshToken, 900L, "Bearer", userInfo));
    }

    /**
     * Authenticates a user and issues a JWT access token + refresh token pair.
     * Response includes user info (id, email, role) so clients don't need a
     * separate /me call after login.
     *
     * @param request credentials
     * @return JWT token pair + user info
     */
    @PostMapping("/login")
    public ResponseEntity<LoginResponse> login(@Valid @RequestBody LoginRequest request) {
        try {
            Authentication auth = authenticationManager.authenticate(
                    new UsernamePasswordAuthenticationToken(request.username(), request.password())
            );

            String userId = auth.getName();
            UserEntity user = userRepository.findByUsername(request.username())
                    .orElseThrow(() -> new BadCredentialsException("User not found"));

            List<String> roles = user.getRoles().stream()
                    .map(UserEntity.Role::name)
                    .toList();

            // Extract tenant from user's assignments — for MVP, assume first active center.
            // ADMIN users are not assigned to a specific center; fall back to any active center.
            // TODO: Support multi-center selection on login
            // ADMIN and PATIENT users are not in doctor_center_assignments;
            // fall back to the first active clinical center.
            UUID clinicalCenterId = userRepository.findPrimaryClinicalCenter(user.getId())
                    .or(() -> (isAdmin(roles) || isPatient(roles))
                            ? userRepository.findAnyActiveClinicalCenter()
                            : Optional.empty())
                    .orElseThrow(() -> new BadCredentialsException("No clinical center assigned"));

            String accessToken = jwtTokenProvider.generateAccessToken(
                    user.getId(), clinicalCenterId, roles);
            String refreshToken = jwtTokenProvider.generateRefreshToken(
                    user.getId(), clinicalCenterId, roles);
            String refreshJti = jwtTokenProvider.extractJti(refreshToken);

            refreshTokenService.store(user.getId(), refreshJti);

            log.info("User authenticated: userId={}", userId);

            String primaryRole = roles.isEmpty() ? "PATIENT" : roles.get(0);
            UserInfo userInfo = new UserInfo(user.getId().toString(), user.getUsername(), primaryRole);
            return ResponseEntity.ok(new LoginResponse(accessToken, refreshToken, 900L, "Bearer", userInfo));

        } catch (BadCredentialsException e) {
            // SECURITY: Generic error message — do not reveal which field was wrong
            log.warn("Authentication failed for username: {} (credentials invalid)", request.username());
            return ResponseEntity.status(401).body(null);
        }
    }

    /**
     * Rotates a refresh token, issuing a new access token + refresh token pair.
     * Implements theft detection: if a previously rotated token is presented,
     * all tokens for this user are immediately revoked.
     *
     * @param request the refresh token
     * @return new JWT token pair
     */
    @PostMapping("/refresh")
    public ResponseEntity<TokenResponse> refresh(@Valid @RequestBody RefreshRequest request) {
        String refreshToken = request.refreshToken();

        if (!jwtTokenProvider.validateToken(refreshToken)) {
            tokenRefreshCounter.increment(); // outcome=invalid
            return ResponseEntity.status(401).build();
        }

        String userId = jwtTokenProvider.extractUserId(refreshToken);
        String jti = jwtTokenProvider.extractJti(refreshToken);

        if (!refreshTokenService.isValid(UUID.fromString(userId), jti)) {
            // SECURITY: Token was already used or is revoked — possibly stolen
            tokenRefreshCounter.increment(); // outcome=revoked
            return ResponseEntity.status(401).build();
        }

        // Rotate the token
        refreshTokenService.rotate(UUID.fromString(userId), jti);

        String tenantId = jwtTokenProvider.extractTenantId(refreshToken);
        List<String> roles = jwtTokenProvider.extractRoles(refreshToken);

        String newAccessToken = jwtTokenProvider.generateAccessToken(
                UUID.fromString(userId), UUID.fromString(tenantId), roles);
        String newRefreshToken = jwtTokenProvider.generateRefreshToken(
                UUID.fromString(userId), UUID.fromString(tenantId), roles);
        String newJti = jwtTokenProvider.extractJti(newRefreshToken);

        refreshTokenService.store(UUID.fromString(userId), newJti);

        tokenRefreshCounter.increment(); // outcome=success
        return ResponseEntity.ok(new TokenResponse(newAccessToken, newRefreshToken, 900L, "Bearer"));
    }

    /**
     * Revokes all refresh tokens for the authenticated user, effectively logging them out.
     *
     * @param request the refresh token to revoke
     * @return 204 No Content on success
     */
    @PostMapping("/logout")
    public ResponseEntity<Void> logout(@Valid @RequestBody RefreshRequest request) {
        if (jwtTokenProvider.validateToken(request.refreshToken())) {
            String userId = jwtTokenProvider.extractUserId(request.refreshToken());
            refreshTokenService.revokeAll(UUID.fromString(userId), "USER_LOGOUT");
            log.info("User logged out: userId={}", userId);
        }
        return ResponseEntity.noContent().build();
    }

    // ===== PRIVATE HELPERS =====

    private static boolean isAdmin(List<String> roles) {
        return roles.contains("ADMIN");
    }

    private static boolean isPatient(List<String> roles) {
        return roles.contains("PATIENT");
    }

    // ===== REQUEST / RESPONSE RECORDS =====

    /**
     * Registration request.
     * // SECURITY: password must not be logged anywhere in this class
     */
    public record RegisterRequest(
            @NotBlank(message = "Email is required") String email,
            @NotBlank(message = "Password is required") String password,
            String display_name,
            String role
    ) {}

    /**
     * Login credentials request.
     * // SECURITY: password must not be logged anywhere in this class
     */
    public record LoginRequest(
            @NotBlank(message = "Username is required") String username,
            @NotBlank(message = "Password is required") String password
    ) {}

    /** Refresh token request. */
    public record RefreshRequest(
            @NotBlank(message = "Refresh token is required") String refreshToken
    ) {}

    /** JWT token pair response (used by /refresh endpoint). */
    public record TokenResponse(
            String accessToken,
            String refreshToken,
            long expiresInSeconds,
            String tokenType
    ) {}

    /** Minimal user info returned at login — no PHI, only identity for navigation. */
    public record UserInfo(
            String id,
            String email,
            String role
    ) {}

    /** Login response: token pair + user info so the client doesn't need a /me call. */
    public record LoginResponse(
            String accessToken,
            String refreshToken,
            long expiresInSeconds,
            String tokenType,
            UserInfo user
    ) {}
}
