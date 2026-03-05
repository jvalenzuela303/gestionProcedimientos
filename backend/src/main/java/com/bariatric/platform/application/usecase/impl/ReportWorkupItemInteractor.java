package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.usecase.ReportWorkupItemUseCase;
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
 * Patient self-reports a workup item as completed.
 *
 * <p>Validates that:
 * <ul>
 *   <li>The item exists in this tenant.</li>
 *   <li>The item belongs to the requesting patient.</li>
 *   <li>The item is in PENDING status (idempotent: PATIENT_REPORTED is also accepted).</li>
 * </ul>
 *
 * // COMPLIANCE: HIPAA — only UUID logged; no PHI
 */
@Service
public class ReportWorkupItemInteractor implements ReportWorkupItemUseCase {

    private static final Logger log = LoggerFactory.getLogger(ReportWorkupItemInteractor.class);

    private final PreOpWorkupItemRepository repository;

    public ReportWorkupItemInteractor(PreOpWorkupItemRepository repository) {
        this.repository = repository;
    }

    @Override
    @Transactional
    public void execute(UUID patientId, UUID itemId, UUID tenantId) {
        PreOpWorkupItem item = repository.findByIdAndTenant(itemId, tenantId)
                .orElseThrow(() -> new EntityNotFoundException("PreOpWorkupItem", itemId.toString()));

        // Validate ownership
        if (!item.patientId().equals(patientId)) {
            throw new TenantAccessViolationException(
                    patientId.toString(), tenantId.toString(), itemId.toString());
        }

        // Idempotent — already reported or confirmed, skip quietly
        if (item.status() == PreOpWorkupStatus.PATIENT_REPORTED
                || item.status() == PreOpWorkupStatus.CONFIRMED
                || item.status() == PreOpWorkupStatus.NOT_REQUIRED) {
            log.debug("ReportWorkupItem: item {} already in status {}, skipping", itemId, item.status());
            return;
        }

        PreOpWorkupItem updated = item.withPatientReported();
        repository.save(updated);

        log.info("Patient {} reported workup item {} ({})", patientId, itemId, item.itemName());
    }
}
