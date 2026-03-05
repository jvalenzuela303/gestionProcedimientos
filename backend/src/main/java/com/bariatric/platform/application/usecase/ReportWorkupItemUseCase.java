package com.bariatric.platform.application.usecase;

import java.util.UUID;

/**
 * Inbound port: patient self-reports a workup item as completed.
 *
 * <p>Changes item status from PENDING → PATIENT_REPORTED.
 * Only the patient who owns the item may call this.
 */
public interface ReportWorkupItemUseCase {

    /**
     * Marks a workup item as patient-reported.
     *
     * @param patientId the patient who owns the item
     * @param itemId    the item to mark
     * @param tenantId  the clinical center (tenant)
     */
    void execute(UUID patientId, UUID itemId, UUID tenantId);
}
