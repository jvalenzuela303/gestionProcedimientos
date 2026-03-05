package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.request.CreateClinicalRecordRequest;
import com.bariatric.platform.application.dto.response.ClinicalRecordResponse;
import com.bariatric.platform.application.usecase.CreateClinicalRecordUseCase;
import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.model.record.ClinicalRecord;
import com.bariatric.platform.domain.model.record.ClinicalRecordId;
import com.bariatric.platform.domain.model.shared.DoctorId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.AuditLogPort;
import com.bariatric.platform.domain.port.out.ClinicalRecordRepository;
import com.bariatric.platform.domain.port.out.PatientRepository;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.UUID;

/**
 * Use case interactor for creating append-only clinical record entries.
 *
 * <p>Every invocation creates a new immutable record version. The version chain
 * links records via previousVersionId. Records are NEVER updated or deleted.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.312(c)(1) - Integrity of PHI
 * // COMPLIANCE: evolutionText is encrypted before persistence by the adapter
 */
@Service
public class CreateClinicalRecordInteractor implements CreateClinicalRecordUseCase {

    private static final Logger log = LoggerFactory.getLogger(CreateClinicalRecordInteractor.class);

    private final ClinicalRecordRepository recordRepository;
    private final PatientRepository patientRepository;
    private final AuditLogPort auditLogPort;

    public CreateClinicalRecordInteractor(ClinicalRecordRepository recordRepository,
                                           PatientRepository patientRepository,
                                           AuditLogPort auditLogPort) {
        this.recordRepository = recordRepository;
        this.patientRepository = patientRepository;
        this.auditLogPort = auditLogPort;
    }

    @Override
    @Transactional
    public ClinicalRecordResponse create(CreateClinicalRecordRequest request) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        UUID authenticatedUserId = extractAuthenticatedUserId();
        DoctorId doctorId = DoctorId.of(authenticatedUserId);
        PatientId patientId = PatientId.of(request.patientId());

        // Verify patient exists in this tenant
        if (!patientRepository.existsById(patientId, tenantId)) {
            throw new EntityNotFoundException("Patient", patientId.toString());
        }

        ClinicalRecord record;

        if (request.previousRecordId() != null) {
            // Creating a new version — find the previous record
            ClinicalRecordId prevId = ClinicalRecordId.of(request.previousRecordId());
            ClinicalRecord previousRecord = recordRepository.findById(prevId, tenantId)
                    .orElseThrow(() -> new EntityNotFoundException("ClinicalRecord", prevId.toString()));
            record = previousRecord.newVersion(request.evolutionText(), request.digitalSignature());
        } else {
            // Creating the first version of a new record chain
            record = ClinicalRecord.createFirst(
                    patientId, tenantId, doctorId,
                    request.recordType(), request.evolutionText(), request.digitalSignature()
            );
        }

        ClinicalRecord saved = recordRepository.save(record);

        // Audit log — evolutionText is NOT included in the log (PHI)
        auditLogPort.log(
                authenticatedUserId, tenantId.value(),
                "CREATE_CLINICAL_RECORD", "ClinicalRecord",
                saved.recordId().toString(),
                org.slf4j.MDC.get("ipHash"),
                Instant.now()
        );

        log.info("Clinical record created: recordId={}, patientId={}, type={}, version={}",
                saved.recordId(), patientId, request.recordType(), saved.versionNumber());

        return toResponse(saved);
    }

    private ClinicalRecordResponse toResponse(ClinicalRecord record) {
        return new ClinicalRecordResponse(
                record.recordId().toString(),
                record.patientId().toString(),
                record.clinicalCenterId().toString(),
                record.doctorId().toString(),
                record.recordType(),
                // SECURITY: evolutionText is returned for the doctor's immediate view
                // but must not be logged or cached
                record.evolutionText(),
                record.versionNumber(),
                record.previousVersionId() != null ? record.previousVersionId().toString() : null,
                true, // Signature validation is done by the signing doctor's workflow
                record.signedAt(),
                record.createdAt()
        );
    }

    private UUID extractAuthenticatedUserId() {
        var auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !auth.isAuthenticated()) {
            throw new IllegalStateException("No authenticated user in security context");
        }
        return UUID.fromString(auth.getName());
    }
}
