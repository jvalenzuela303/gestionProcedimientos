package com.bariatric.platform.application.usecase;

import java.util.UUID;

/**
 * Inbound port: doctor confirms (or marks not-required) a workup item.
 *
 * <p>Changes item status to CONFIRMED. Only DOCTOR role may call this.
 */
public interface ConfirmWorkupItemUseCase {

    /**
     * Confirms a workup item as completed by the medical team.
     *
     * @param patientId the patient who owns the item
     * @param itemId    the item to confirm
     * @param doctorId  the confirming doctor's user UUID
     * @param tenantId  the clinical center (tenant)
     * @param notes     optional clinical notes
     */
    void execute(UUID patientId, UUID itemId, UUID doctorId, UUID tenantId, String notes);
}
