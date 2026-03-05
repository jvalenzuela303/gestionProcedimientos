package com.bariatric.platform.infrastructure.persistence.entity;

import jakarta.persistence.CollectionTable;
import jakarta.persistence.Column;
import jakarta.persistence.ElementCollection;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.FetchType;
import jakarta.persistence.Id;
import jakarta.persistence.JoinColumn;
import jakarta.persistence.Table;

import java.time.Instant;
import java.util.HashSet;
import java.util.Set;
import java.util.UUID;

/**
 * JPA entity for platform users (doctors, admins, coordinators).
 *
 * <p>Users can belong to multiple clinical centers via the doctor_center_assignments table.
 * Authentication is JWT-based — no session state is stored in this entity.
 *
 * // SECURITY: Password is bcrypt-hashed (cost factor 12+) — never stored in plaintext
 * // COMPLIANCE: HIPAA 45 CFR §164.312(d) - Person or entity authentication
 */
@Entity
@Table(name = "users")
public class UserEntity {

    /**
     * Defines the RBAC roles available in the bariatric platform.
     */
    public enum Role {
        /** Registered patient with access to their own records only. */
        PATIENT,
        /** Clinician (surgeon, specialist) with full clinical access within assigned centers. */
        DOCTOR,
        /** Clinical center administrator with tenant-scoped administrative access. */
        ADMIN
    }

    @Id
    @Column(name = "id", updatable = false, nullable = false)
    private UUID id;

    /**
     * Unique username for authentication (typically email).
     * // COMPLIANCE: GDPR - Username may be PII; stored but not PHI in clinical context
     */
    @Column(name = "username", nullable = false, unique = true, length = 254)
    private String username;

    /**
     * Bcrypt-hashed password.
     * // SECURITY: BCrypt cost factor >= 12 required; raw password never stored
     */
    @Column(name = "password_hash", nullable = false)
    private String passwordHash;

    @Column(name = "is_active", nullable = false)
    private boolean active = true;

    @Column(name = "is_locked", nullable = false)
    private boolean locked = false;

    /** Number of consecutive failed login attempts. Reset on successful login. */
    @Column(name = "failed_login_attempts")
    private int failedLoginAttempts = 0;

    /** Timestamp of account lockout, if locked. */
    @Column(name = "locked_at")
    private Instant lockedAt;

    /**
     * The roles assigned to this user.
     * Stored in a separate join table for normalized RBAC.
     */
    @ElementCollection(fetch = FetchType.EAGER)
    @CollectionTable(name = "user_roles", joinColumns = @JoinColumn(name = "user_id"))
    @Column(name = "role")
    @Enumerated(EnumType.STRING)
    private Set<Role> roles = new HashSet<>();

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "updated_at")
    private Instant updatedAt;

    public UserEntity() {
        // Required by JPA
    }

    // ===== GETTERS AND SETTERS =====

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public String getUsername() { return username; }
    public void setUsername(String username) { this.username = username; }

    public String getPasswordHash() { return passwordHash; }
    public void setPasswordHash(String passwordHash) { this.passwordHash = passwordHash; }

    public boolean isActive() { return active; }
    public void setActive(boolean active) { this.active = active; }

    public boolean isLocked() { return locked; }
    public void setLocked(boolean locked) { this.locked = locked; }

    public int getFailedLoginAttempts() { return failedLoginAttempts; }
    public void setFailedLoginAttempts(int failedLoginAttempts) { this.failedLoginAttempts = failedLoginAttempts; }

    public Instant getLockedAt() { return lockedAt; }
    public void setLockedAt(Instant lockedAt) { this.lockedAt = lockedAt; }

    public Set<Role> getRoles() { return roles; }
    public void setRoles(Set<Role> roles) { this.roles = roles; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }

    public Instant getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Instant updatedAt) { this.updatedAt = updatedAt; }
}
