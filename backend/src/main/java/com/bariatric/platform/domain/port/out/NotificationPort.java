package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.notification.InAppNotification;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.util.List;
import java.util.UUID;

/**
 * Output port for delivering and querying in-application notifications.
 *
 * <p>Notifications serve as the primary user-facing feedback mechanism when domain
 * events occur (surgery scheduled, appointment confirmed, lifecycle changed).
 * The port decouples the domain from the concrete delivery mechanism (database row,
 * push notification, or email), allowing multiple adapters to be swapped independently.
 *
 * <p>All notification bodies must be pre-sanitized by the caller — no PHI should
 * appear in notification titles or bodies (only reference IDs and generic clinical labels).
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.310(d)(2) - Audit controls: notification delivery
 *               is logged separately from the notification content itself.
 * // COMPLIANCE: GDPR Art. 25 - Privacy by design: notification content is minimal
 */
public interface NotificationPort {

    /**
     * Persists an in-app notification and optionally sends an email to the user.
     *
     * <p>The email delivery is best-effort and non-blocking — failure to send email
     * must never prevent the in-app notification from being persisted.
     *
     * @param userId            the target user's UUID
     * @param tenantId          the clinical center (tenant) context
     * @param title             short display title (must not contain PHI)
     * @param body              full notification body (must not contain PHI)
     * @param notificationType  one of the notification type constants
     * @param referenceId       optional UUID of the associated clinical resource
     * @param referenceType     optional type label: SURGERY, APPOINTMENT, or PATIENT
     */
    void notify(UUID userId, TenantId tenantId, String title, String body,
                String notificationType, UUID referenceId, String referenceType);

    /**
     * Retrieves the most recent notifications for a user within a clinical center.
     *
     * @param userId   the user whose notifications are requested
     * @param tenantId the tenant scope (clinical center)
     * @param limit    maximum number of notifications to return (descending by createdAt)
     * @return list of notifications, most recent first
     */
    List<InAppNotification> findByUser(UUID userId, TenantId tenantId, int limit);

    /**
     * Marks a specific notification as read for a user.
     *
     * <p>The user constraint prevents users from marking other users' notifications.
     *
     * @param notificationId the notification to mark as read
     * @param userId         the authenticated user — must own this notification
     */
    void markAsRead(UUID notificationId, UUID userId);

    /**
     * Counts unread notifications for a user within a clinical center.
     *
     * <p>Used to populate the notification badge count in the mobile app header.
     *
     * @param userId   the user whose unread count is requested
     * @param tenantId the tenant scope
     * @return total number of unread notifications
     */
    int countUnread(UUID userId, TenantId tenantId);
}
