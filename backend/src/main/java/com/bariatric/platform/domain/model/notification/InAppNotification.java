package com.bariatric.platform.domain.model.notification;

import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.Instant;
import java.util.UUID;

/**
 * Domain record representing an in-application notification delivered to a user.
 *
 * <p>Notifications are write-once and append-only. The only mutable field in practice
 * is {@link #isRead}, updated via {@code markAsRead()}. No PHI is stored here —
 * only a reference ID pointing to the associated clinical resource.
 *
 * <p>This is a pure Java 21 record — zero Spring/JPA annotations.
 *
 * // COMPLIANCE: HIPAA — notification body must describe the event type without
 *               including patient names, dates of birth, or other PHI directly.
 *               Reference IDs allow authorized users to look up details separately.
 */
public record InAppNotification(

        /** Synthetic UUID primary key for this notification row. */
        UUID id,

        /** The user (patient, doctor, or admin) who should receive this notification. */
        UUID userId,

        /** The clinical center (tenant) context for this notification. */
        TenantId clinicalCenterId,

        /** Short notification title displayed in the notification tray. */
        String title,

        /** Full notification body text. Must not contain PHI. */
        String body,

        /**
         * Categorization of this notification for display and routing.
         * Aligns with the CHECK constraint in the notifications table.
         */
        String notificationType,

        /**
         * Optional UUID of the associated clinical resource (surgery, appointment, patient).
         * Used by the frontend to navigate to the relevant detail screen.
         */
        UUID referenceId,

        /**
         * The type of resource that referenceId points to.
         * Values: SURGERY, APPOINTMENT, PATIENT. Nullable if no reference.
         */
        String referenceType,

        /** Whether the user has already read/acknowledged this notification. */
        boolean isRead,

        /** Timestamp when this notification was created. UTC. */
        Instant createdAt

) {
}
