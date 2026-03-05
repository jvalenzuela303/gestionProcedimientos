package com.bariatric.platform.infrastructure.persistence.repo;

import com.bariatric.platform.domain.model.record.RecordType;
import com.bariatric.platform.infrastructure.persistence.entity.ClinicalRecordEntity;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Spring Data JPA repository for ClinicalRecordEntity.
 *
 * // SECURITY: ALL queries must include clinicalCenterId — tenant isolation mandatory
 * // COMPLIANCE: Records are append-only — no delete methods exposed
 */
public interface ClinicalRecordJpaRepository extends JpaRepository<ClinicalRecordEntity, UUID> {

    Optional<ClinicalRecordEntity> findByIdAndClinicalCenterId(UUID id, UUID clinicalCenterId);

    List<ClinicalRecordEntity> findByPatientIdAndClinicalCenterIdOrderByVersionNumberAsc(
            UUID patientId, UUID clinicalCenterId);

    List<ClinicalRecordEntity> findByPatientIdAndClinicalCenterIdAndRecordTypeOrderByVersionNumberAsc(
            UUID patientId, UUID clinicalCenterId, RecordType recordType);

    /**
     * Retrieves the latest version of each record chain for a patient.
     * A record is the latest version if no other record references it as previousVersionId.
     */
    @Query("""
           SELECT r FROM ClinicalRecordEntity r
           WHERE r.patientId = :patientId
             AND r.clinicalCenterId = :clinicalCenterId
             AND r.id NOT IN (
               SELECT r2.previousVersionId FROM ClinicalRecordEntity r2
               WHERE r2.patientId = :patientId
                 AND r2.clinicalCenterId = :clinicalCenterId
                 AND r2.previousVersionId IS NOT NULL
             )
           ORDER BY r.createdAt DESC
           """)
    List<ClinicalRecordEntity> findLatestVersionsByPatientId(
            @Param("patientId") UUID patientId,
            @Param("clinicalCenterId") UUID clinicalCenterId);
}
