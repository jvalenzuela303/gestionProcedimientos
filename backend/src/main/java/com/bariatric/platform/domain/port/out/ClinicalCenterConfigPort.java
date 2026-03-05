package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.shared.TenantId;

/**
 * Output port for retrieving clinical center configuration parameters.
 *
 * <p>Clinical centers have configurable operational parameters that affect domain logic:
 * <ul>
 *   <li>Maximum daily surgeries (OR capacity)</li>
 *   <li>Data retention period (HIPAA/GDPR compliance)</li>
 *   <li>Supported surgery types</li>
 * </ul>
 *
 * <p>Configuration is cached in Redis (key: {@code tenant:{clinicalCenterId}:config})
 * with a 5-minute TTL to reduce database load while keeping settings reasonably fresh.
 */
public interface ClinicalCenterConfigPort {

    /**
     * Returns the maximum number of surgery capacity slots that can be scheduled
     * per day at the given clinical center.
     *
     * <p>Revision surgeries consume 2 slots, standard procedures consume 1 slot.
     * The total capacity consumed is compared against this value.
     *
     * @param tenantId the clinical center's tenant identifier
     * @return the configured maximum daily surgery capacity slots
     */
    int getMaxDailySurgeries(TenantId tenantId);

    /**
     * Returns the data retention period in months for patient records at this center.
     * Used by scheduled cleanup jobs to enforce GDPR/HIPAA retention policies.
     *
     * @param tenantId the clinical center's tenant identifier
     * @return the configured retention period in months
     */
    int getDataRetentionMonths(TenantId tenantId);

    /**
     * Returns the time zone identifier for this clinical center (e.g., "America/Mexico_City").
     * Used for scheduling operations that must be interpreted in local time.
     *
     * @param tenantId the clinical center's tenant identifier
     * @return the IANA time zone identifier string
     */
    String getTimeZone(TenantId tenantId);
}
