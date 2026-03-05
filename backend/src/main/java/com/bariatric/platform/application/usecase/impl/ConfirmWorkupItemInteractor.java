package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.usecase.ConfirmWorkupItemUseCase;
import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.exception.TenantAccessViolationException;
import com.bariatric.platform.domain.model.preop.PreOpWorkupItem;
import com.bariatric.platform.domain.model.preop.PreOpWorkupStatus;
import com.bariatric.platform.domain.port.out.PreOpWorkupItemRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.UUID;

/**
 * Doctor confirms a pre-op workup item.
 *
 * <p>Validates that:
 * <ul>
 *   <li>The item exists in this tenant.</li>
 *   <li>The item belongs to the specified patient.</li>
 * </ul>
 * Items already CONFIRMED or NOT_REQUIRED are updated idempotently.
 *
 * // COMPLIANCE: HIPAA — confirming doctor's UUID is stored for audit trail
 */
@Service
public class ConfirmWorkupItemInteractor implements ConfirmWorkupItemUseCase {

    private static final Logger log = LoggerFactory.getLogger(ConfirmWorkupItemInteractor.class);

    private final PreOpWorkupItemRepository repository;

    public ConfirmWorkupItemInteractor(PreOpWorkupItemRepository repository) {
        this.repository = repository;
    }

    @Override
    @Transactional
    public void execute(UUID patientId, UUID itemId, UUID doctorId, UUID tenantId, String notes) {
        PreOpWorkupItem item = repository.findByIdAndTenant(itemId, tenantId)
                .orElseThrow(() -> new EntityNotFoundException("PreOpWorkupItem", itemId.toString()));

        // Validate item belongs to specified patient
        if (!item.patientId().equals(patientId)) {
            throw new TenantAccessViolationException(
                    doctorId.toString(), tenantId.toString(), patientId.toString());
        }

        // Already confirmed — allow re-confirm to update notes, otherwise skip
        if (item.status() == PreOpWorkupStatus.CONFIRMED) {
            log.debug("ConfirmWorkupItem: item {} already confirmed, updating notes", itemId);
        }

        PreOpWorkupItem confirmed = item.withConfirmed(doctorId, notes);
        repository.save(confirmed);

        log.info("Doctor {} confirmed workup item {} ({}) for patient {}",
                doctorId, itemId, item.itemName(), patientId);
    }
}
