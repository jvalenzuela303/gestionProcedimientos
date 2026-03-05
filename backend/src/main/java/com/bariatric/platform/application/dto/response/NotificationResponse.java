package com.bariatric.platform.application.dto.response;

/**
 * Response DTO for in-app notification data.
 *
 * <p>Contains no PHI — only generic titles, bodies, and reference UUIDs.
 * The frontend uses referenceId + referenceType to navigate to the associated
 * clinical detail screen when the user taps on the notification.
 *
 * // COMPLIANCE: HIPAA — all notification content must be pre-sanitized by the emitting service
 */
public record NotificationResponse(

        /** The notification's synthetic UUID. */
        String id,

        /** Short display title for the notification tray entry. */
        String title,

        /** Full notification body text. Must contain no PHI. */
        String body,

        /**
         * Category type. One of: SURGERY_SCHEDULED, SURGERY_CANCELLED, SURGERY_UPDATED,
         * APPOINTMENT_SCHEDULED, APPOINTMENT_CANCELLED, WORKUP_CONFIRMED,
         * LIFECYCLE_CHANGED, GENERAL.
         */
        String notificationType,

        /**
         * UUID of the associated clinical resource, if any.
         * Used by the frontend to navigate to the correct detail screen.
         */
        String referenceId,

        /**
         * Resource type: SURGERY, APPOINTMENT, or PATIENT. May be null.
         */
        String referenceType,

        /** Whether the authenticated user has already read this notification. */
        boolean isRead,

        /** ISO-8601 formatted creation timestamp. */
        String createdAt

) {
}
