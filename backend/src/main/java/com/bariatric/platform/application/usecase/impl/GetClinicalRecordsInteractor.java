package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.ClinicalRecordResponse;
import com.bariatric.platform.application.usecase.GetClinicalRecordsUseCase;
import com.bariatric.platform.domain.model.record.ClinicalRecord;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.ClinicalRecordRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * Interactor that retrieves all clinical record versions for a patient.
 *
 * <p>Returns the full chronological history ordered oldest-first.
 * Access is restricted to DOCTOR and ADMIN roles at the controller layer.
 *
 * // SECURITY: evolutionText in responses contains PHI — restrict to DOCTOR/ADMIN only
 * // COMPLIANCE: HIPAA 45 CFR §164.312(e)(1) - Transmission security: HTTPS only
 */
@Service
@Transactional(readOnly = true)
public class GetClinicalRecordsInteractor implements GetClinicalRecordsUseCase {

    private final ClinicalRecordRepository recordRepository;

    public GetClinicalRecordsInteractor(ClinicalRecordRepository recordRepository) {
        this.recordRepository = recordRepository;
    }

    @Override
    public List<ClinicalRecordResponse> getRecords(PatientId patientId, TenantId clinicalCenterId) {
        return recordRepository.findByPatientId(patientId, clinicalCenterId)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    private ClinicalRecordResponse toResponse(ClinicalRecord record) {
        return new ClinicalRecordResponse(
                record.recordId().toString(),
                record.patientId().toString(),
                record.clinicalCenterId().toString(),
                record.doctorId().toString(),
                record.recordType(),
                record.evolutionText(),
                record.versionNumber(),
                record.previousVersionId() != null ? record.previousVersionId().toString() : null,
                true,
                record.signedAt(),
                record.createdAt()
        );
    }
}
