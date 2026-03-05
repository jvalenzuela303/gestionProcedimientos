package com.bariatric.platform.application.dto.response;

import com.bariatric.platform.domain.model.surgery.SurgeryStatus;
import com.bariatric.platform.domain.model.surgery.SurgeryType;

import java.time.Instant;
import java.util.UUID;

/**
 * Response DTO for surgery data.
 * Contains no PHI — only synthetic identifiers and clinical procedure data.
 */
public record SurgeryResponse(

        /** The surgery's synthetic UUID identifier. */
        String surgeryId,

        /** The patient's synthetic UUID identifier. */
        String patientId,

        /** The clinical center UUID. */
        String clinicalCenterId,

        /** The surgeon's UUID. */
        String surgeonId,

        /** Scheduled start time of the surgery. */
        Instant scheduledAt,

        /** The type of bariatric procedure. */
        SurgeryType surgeryType,

        /** The full clinical name of the procedure. */
        String surgeryTypeClinicalName,

        /** Current status of the surgery. */
        SurgeryStatus status,

        /** The operating room UUID. */
        String operatingRoomId,

        /** Capacity slots consumed (1 for standard, 2 for revision). */
        int capacitySlot,

        /** Timestamp when the surgery booking was created. */
        Instant createdAt

) {
}
