package com.bariatric.platform.application.dto.request;

import com.bariatric.platform.domain.model.surgery.SurgeryType;
import jakarta.validation.constraints.Future;
import jakarta.validation.constraints.NotNull;

import java.time.Instant;
import java.util.UUID;

/**
 * Request DTO for scheduling a bariatric surgery.
 *
 * <p>The authenticated user's tenant context provides the clinicalCenterId —
 * it is not accepted from the request to prevent tenant injection attacks.
 */
public record ScheduleSurgeryRequest(

        /**
         * The patient for whom surgery is being scheduled.
         * Must be in SURGERY_SCHEDULED lifecycle stage or earlier.
         */
        @NotNull(message = "Patient ID is required")
        UUID patientId,

        /**
         * The surgeon assigned to perform this procedure.
         * Must be assigned to the authenticated clinical center.
         */
        @NotNull(message = "Surgeon ID is required")
        UUID surgeonId,

        /**
         * The scheduled start time for the procedure.
         * Must be in the future.
         */
        @NotNull(message = "Scheduled time is required")
        @Future(message = "Surgery must be scheduled for a future date/time")
        Instant scheduledAt,

        /**
         * The type of bariatric procedure to be performed.
         */
        @NotNull(message = "Surgery type is required")
        SurgeryType surgeryType,

        /**
         * The UUID of the operating room to be reserved for this surgery.
         */
        @NotNull(message = "Operating room ID is required")
        UUID operatingRoomId

) {
}
