package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.response.NotificationResponse;
import com.bariatric.platform.domain.model.notification.InAppNotification;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.NotificationPort;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * REST controller for retrieving and managing in-app notifications.
 *
 * <p>Notifications are always scoped to the authenticated user's identity AND
 * the current tenant (clinical center from JWT claim). This prevents one user
 * from reading another user's notifications even within the same center.
 *
 * // SECURITY: All endpoints require authentication; userId extracted from JWT sub claim
 * // COMPLIANCE: HIPAA — notification responses contain no PHI
 */
@RestController
@RequestMapping("/api/v1/notifications")
public class NotificationController {

    private final NotificationPort notificationPort;

    public NotificationController(NotificationPort notificationPort) {
        this.notificationPort = notificationPort;
    }

    /**
     * Returns the most recent notifications for the authenticated user.
     *
     * <p>Notifications are filtered by both userId (the authenticated JWT subject)
     * and tenantId (the clinical center from the JWT tenant_id claim).
     *
     * @param limit maximum number of notifications to return (default 50, max 100)
     * @return list of notification responses ordered by creation time descending
     */
    @GetMapping
    @PreAuthorize("hasAnyRole('PATIENT', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<List<NotificationResponse>> getNotifications(
            @RequestParam(defaultValue = "50") int limit) {
        UUID userId = extractAuthenticatedUserId();
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        int safeLimit = Math.min(limit, 100); // cap at 100 to prevent large result sets
        List<InAppNotification> notifications = notificationPort.findByUser(userId, tenantId, safeLimit);
        return ResponseEntity.ok(notifications.stream().map(this::toResponse).toList());
    }

    /**
     * Marks a specific notification as read for the authenticated user.
     *
     * <p>The implementation ensures users can only mark their own notifications as read
     * via the user_id constraint in the UPDATE query.
     *
     * @param id the notification UUID to mark as read
     * @return 204 No Content on success
     */
    @PutMapping("/{id}/read")
    @PreAuthorize("hasAnyRole('PATIENT', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<Void> markRead(@PathVariable UUID id) {
        UUID userId = extractAuthenticatedUserId();
        notificationPort.markAsRead(id, userId);
        return ResponseEntity.noContent().build();
    }

    /**
     * Returns the count of unread notifications for the authenticated user.
     *
     * <p>Used by the mobile app to populate the notification badge in the header.
     *
     * @return JSON object with a single "count" key
     */
    @GetMapping("/unread-count")
    @PreAuthorize("hasAnyRole('PATIENT', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<Map<String, Integer>> getUnreadCount() {
        UUID userId = extractAuthenticatedUserId();
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        int count = notificationPort.countUnread(userId, tenantId);
        return ResponseEntity.ok(Map.of("count", count));
    }

    private NotificationResponse toResponse(InAppNotification n) {
        return new NotificationResponse(
                n.id().toString(),
                n.title(),
                n.body(),
                n.notificationType(),
                n.referenceId() != null ? n.referenceId().toString() : null,
                n.referenceType(),
                n.isRead(),
                n.createdAt().toString()
        );
    }

    // SECURITY: userId extracted from Spring Security context — not from request body or param
    private UUID extractAuthenticatedUserId() {
        var auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !auth.isAuthenticated()) {
            throw new IllegalStateException("No authenticated user in security context");
        }
        return UUID.fromString(auth.getName());
    }
}
