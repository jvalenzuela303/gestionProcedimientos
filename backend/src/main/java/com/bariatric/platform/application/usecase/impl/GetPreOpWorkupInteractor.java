package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.PreOpWorkupResponse;
import com.bariatric.platform.application.usecase.GetPreOpWorkupUseCase;
import com.bariatric.platform.domain.model.preop.PreOpWorkupItem;
import com.bariatric.platform.domain.model.preop.PreOpWorkupStatus;
import com.bariatric.platform.domain.port.out.PreOpWorkupItemRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

/**
 * Retrieves (and lazily initializes) the pre-op workup checklist for a patient.
 *
 * <p>On first access, generates the IFSO-standard 10-item set automatically so
 * the patient immediately sees the full checklist without any manual seeding.
 *
 * // COMPLIANCE: HIPAA — no PHI logged; only UUIDs
 */
@Service
public class GetPreOpWorkupInteractor implements GetPreOpWorkupUseCase {

    private static final Logger log = LoggerFactory.getLogger(GetPreOpWorkupInteractor.class);

    /** IFSO standard pre-op workup items: name + category + sort_order. */
    private static final List<String[]> IFSO_ITEMS = List.of(
            new String[]{"Hemograma completo", "laboratory", "0"},
            new String[]{"Perfil metabolico (glucosa, lipidos, funcion hepatica y renal)", "laboratory", "1"},
            new String[]{"Electrocardiograma (ECG)", "evaluation", "2"},
            new String[]{"Radiografia de torax", "imaging", "3"},
            new String[]{"Ecografia abdominal", "imaging", "4"},
            new String[]{"Endoscopia digestiva alta", "specialty", "5"},
            new String[]{"Evaluacion nutricional", "evaluation", "6"},
            new String[]{"Evaluacion psicologica", "evaluation", "7"},
            new String[]{"Evaluacion anestesica pre-operatoria", "evaluation", "8"},
            new String[]{"Polisomnografia (PSG) — si IMC > 50 o sospecha SAHOS", "specialty", "9"}
    );

    private final PreOpWorkupItemRepository repository;

    public GetPreOpWorkupInteractor(PreOpWorkupItemRepository repository) {
        this.repository = repository;
    }

    @Override
    @Transactional
    public PreOpWorkupResponse execute(UUID patientId, UUID tenantId) {
        List<PreOpWorkupItem> items = repository.findByPatient(patientId, tenantId);

        // Lazy initialization — generate IFSO standard set on first access
        if (items.isEmpty()) {
            log.info("Generating IFSO pre-op checklist for patientId={}, tenantId={}", patientId, tenantId);
            items = generateIfsoItems(patientId, tenantId);
            items = repository.saveAll(items);
        }

        return toResponse(patientId, items);
    }

    // -------------------------------------------------------------------------
    // Private helpers
    // -------------------------------------------------------------------------

    private List<PreOpWorkupItem> generateIfsoItems(UUID patientId, UUID tenantId) {
        return IFSO_ITEMS.stream()
                .map(row -> PreOpWorkupItem.createPending(
                        patientId, tenantId,
                        row[0],               // itemName
                        row[1],               // category
                        Integer.parseInt(row[2]) // sortOrder
                ))
                .toList();
    }

    private PreOpWorkupResponse toResponse(UUID patientId, List<PreOpWorkupItem> items) {
        long confirmed = items.stream()
                .filter(i -> i.status() == PreOpWorkupStatus.CONFIRMED
                          || i.status() == PreOpWorkupStatus.NOT_REQUIRED)
                .count();
        long reported = items.stream()
                .filter(i -> i.status() == PreOpWorkupStatus.PATIENT_REPORTED)
                .count();
        long pending = items.stream()
                .filter(i -> i.status() == PreOpWorkupStatus.PENDING)
                .count();

        String overallStatus;
        if (confirmed == items.size()) {
            overallStatus = "COMPLETE";
        } else if (confirmed > 0 || reported > 0) {
            overallStatus = "IN_PROGRESS";
        } else {
            overallStatus = "PENDING";
        }

        List<PreOpWorkupResponse.PreOpWorkupItemResponse> itemDtos = items.stream()
                .sorted((a, b) -> Integer.compare(a.sortOrder(), b.sortOrder()))
                .map(this::toItemResponse)
                .toList();

        return new PreOpWorkupResponse(
                patientId.toString(),
                items.size(),
                (int) confirmed,
                (int) reported,
                (int) pending,
                overallStatus,
                itemDtos
        );
    }

    private PreOpWorkupResponse.PreOpWorkupItemResponse toItemResponse(PreOpWorkupItem item) {
        return new PreOpWorkupResponse.PreOpWorkupItemResponse(
                item.id().toString(),
                item.itemName(),
                item.category(),
                item.status().name(),
                item.completedAt() != null ? item.completedAt().toString() : null,
                item.notes()
        );
    }
}
