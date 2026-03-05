package com.bariatric.platform.domain.event;

import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.Instant;
import java.util.UUID;

/**
 * Domain event raised when a bariatric surgery is successfully scheduled.
 *
 * <p>Published after the Surgery aggregate is persisted. Listeners use this event
 * to send in-app and email notifications to the patient and surgeon without
 * coupling the scheduling interactor to the notification infrastructure.
 *
 * <p>The event carries only synthetic identifiers — no PHI.
 *
 * // COMPLIANCE: HIPAA — No PII or PHI in this record; only UUIDs and clinical metadata
 */
public record SurgeryScheduledEvent(

        /** The persisted surgery's synthetic UUID. */
        UUID surgeryId,

        /**
         * The user_id of the patient whose surgery was scheduled.
         * Used to route the in-app notification to the correct patient account.
         */
        UUID patientUserId,

        /**
         * The user_id of the surgeon assigned to perform the procedure.
         * Surgeons ARE platform users, so this is their users.id.
         */
        UUID surgeonUserId,

        /** The clinical center (tenant) where the surgery takes place. */
        TenantId tenantId,

        /** The UTC timestamp when the surgery is scheduled to begin. */
        Instant scheduledAt,

        /** The name of the surgery type (e.g., "SLEEVE", "BYPASS"). */
        String surgeryTypeName

) {
}
