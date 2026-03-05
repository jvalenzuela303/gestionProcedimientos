package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.preop.PreOpWorkupItem;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Output port for pre-operative workup item persistence.
 *
 * // SECURITY: All queries must include clinicalCenterId for tenant isolation.
 */
public interface PreOpWorkupItemRepository {

    /**
     * Retrieves all workup items for a patient within a clinical center.
     *
     * @param patientId        the patient
     * @param clinicalCenterId the tenant
     * @return list ordered by sort_order ascending
     */
    List<PreOpWorkupItem> findByPatient(UUID patientId, UUID clinicalCenterId);

    /**
     * Finds a specific item by ID, tenant-scoped.
     *
     * @param itemId           the item UUID
     * @param clinicalCenterId the tenant
     * @return optional item
     */
    Optional<PreOpWorkupItem> findByIdAndTenant(UUID itemId, UUID clinicalCenterId);

    /**
     * Persists a single item (insert or update).
     *
     * @param item the item to save
     * @return the saved item
     */
    PreOpWorkupItem save(PreOpWorkupItem item);

    /**
     * Persists a list of items (batch insert for initial generation).
     *
     * @param items the items to save
     * @return saved items
     */
    List<PreOpWorkupItem> saveAll(List<PreOpWorkupItem> items);
}
