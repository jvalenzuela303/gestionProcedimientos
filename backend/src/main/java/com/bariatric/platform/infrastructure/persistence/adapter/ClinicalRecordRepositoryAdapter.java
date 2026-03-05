package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.model.record.ClinicalRecord;
import com.bariatric.platform.domain.model.record.ClinicalRecordId;
import com.bariatric.platform.domain.model.record.RecordType;
import com.bariatric.platform.domain.model.shared.DoctorId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.ClinicalRecordRepository;
import com.bariatric.platform.infrastructure.persistence.entity.ClinicalRecordEntity;
import com.bariatric.platform.infrastructure.persistence.repo.ClinicalRecordJpaRepository;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Adapter implementing the domain {@link ClinicalRecordRepository} port using Spring Data JPA.
 *
 * <p>SECURITY NOTE: The {@code evolutionText} field contains PHI and must be encrypted
 * at rest using AES-256-GCM before persistence. The current DEV implementation
 * stores the text as-is. Replace with an encryption service before any PHI processing.
 *
 * // SECURITY: DEV PLACEHOLDER — encryption not implemented in this version
 * // COMPLIANCE: HIPAA 45 CFR §164.312(a)(2)(iv) — encryption required in production
 */
@Component
public class ClinicalRecordRepositoryAdapter implements ClinicalRecordRepository {

    private static final Logger log = LoggerFactory.getLogger(ClinicalRecordRepositoryAdapter.class);

    private final ClinicalRecordJpaRepository jpaRepository;

    public ClinicalRecordRepositoryAdapter(ClinicalRecordJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public ClinicalRecord save(ClinicalRecord record) {
        ClinicalRecordEntity entity = toEntity(record);
        ClinicalRecordEntity saved = jpaRepository.save(entity);
        log.debug("Saved clinical record id={} patient={} version={}",
                saved.getId(), saved.getPatientId(), saved.getVersionNumber());
        return toDomain(saved);
    }

    @Override
    public Optional<ClinicalRecord> findById(ClinicalRecordId recordId, TenantId clinicalCenterId) {
        return jpaRepository
                .findByIdAndClinicalCenterId(recordId.value(), clinicalCenterId.value())
                .map(this::toDomain);
    }

    @Override
    public List<ClinicalRecord> findByPatientId(PatientId patientId, TenantId clinicalCenterId) {
        return jpaRepository
                .findByPatientIdAndClinicalCenterIdOrderByVersionNumberAsc(
                        patientId.value(), clinicalCenterId.value())
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public List<ClinicalRecord> findByPatientIdAndType(PatientId patientId,
                                                        TenantId clinicalCenterId,
                                                        RecordType recordType) {
        return jpaRepository
                .findByPatientIdAndClinicalCenterIdAndRecordTypeOrderByVersionNumberAsc(
                        patientId.value(), clinicalCenterId.value(), recordType)
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public List<ClinicalRecord> findLatestVersionsByPatientId(PatientId patientId,
                                                               TenantId clinicalCenterId) {
        return jpaRepository
                .findLatestVersionsByPatientId(patientId.value(), clinicalCenterId.value())
                .stream()
                .map(this::toDomain)
                .toList();
    }

    // ── Mapping ─────────────────────────────────────────────────────────────

    private ClinicalRecordEntity toEntity(ClinicalRecord record) {
        ClinicalRecordEntity entity = new ClinicalRecordEntity();
        entity.setId(record.recordId().value());
        entity.setPatientId(record.patientId().value());
        entity.setClinicalCenterId(record.clinicalCenterId().value());
        entity.setDoctorId(record.doctorId().value());
        entity.setRecordType(record.recordType());
        // DEV: storing plaintext — replace with AES-256-GCM in production
        entity.setEvolutionTextEncrypted(record.evolutionText());
        entity.setVersionNumber(record.versionNumber());
        entity.setPreviousVersionId(
                record.previousVersionId() != null ? record.previousVersionId().value() : null);
        entity.setDigitalSignature(record.digitalSignature());
        entity.setSignedAt(record.signedAt());
        entity.setCreatedAt(record.createdAt());
        return entity;
    }

    private ClinicalRecord toDomain(ClinicalRecordEntity entity) {
        UUID prevId = entity.getPreviousVersionId();
        return new ClinicalRecord(
                new ClinicalRecordId(entity.getId()),
                new PatientId(entity.getPatientId()),
                new TenantId(entity.getClinicalCenterId()),
                new DoctorId(entity.getDoctorId()),
                entity.getRecordType(),
                // DEV: reading plaintext — replace with AES-256-GCM decryption in production
                entity.getEvolutionTextEncrypted(),
                entity.getVersionNumber(),
                prevId != null ? new ClinicalRecordId(prevId) : null,
                entity.getDigitalSignature(),
                entity.getSignedAt(),
                entity.getCreatedAt()
        );
    }
}
