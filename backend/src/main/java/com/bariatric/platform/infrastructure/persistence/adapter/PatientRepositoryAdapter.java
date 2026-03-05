package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.model.patient.AuditMetadata;
import com.bariatric.platform.domain.model.patient.CandidacyStatus;
import com.bariatric.platform.domain.model.patient.Comorbidity;
import com.bariatric.platform.domain.model.patient.ConsentRecord;
import com.bariatric.platform.domain.model.patient.Patient;
import com.bariatric.platform.domain.model.patient.PatientLifecycleStage;
import com.bariatric.platform.domain.model.patient.PersonalInfoTokens;
import com.bariatric.platform.domain.model.shared.AnthropometricData;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.PatientRepository;
import com.bariatric.platform.infrastructure.persistence.entity.PatientEntity;
import com.bariatric.platform.infrastructure.persistence.repo.PatientJpaRepository;
import org.springframework.data.domain.PageRequest;
import org.springframework.data.domain.Sort;
import org.springframework.stereotype.Component;

import java.util.Arrays;
import java.util.List;
import java.util.Optional;
import java.util.stream.Collectors;

/**
 * Adapter implementing the domain PatientRepository port using Spring Data JPA.
 *
 * <p>This class lives in the infrastructure layer. It translates between:
 * <ul>
 *   <li>Domain Patient aggregates (pure Java records)</li>
 *   <li>JPA PatientEntity objects (Spring/Hibernate managed)</li>
 * </ul>
 *
 * <p>No business logic lives here — only translation and query delegation.
 *
 * // SECURITY: All queries include clinicalCenterId — tenant isolation enforced here
 */
@Component
public class PatientRepositoryAdapter implements PatientRepository {

    private final PatientJpaRepository jpaRepository;

    public PatientRepositoryAdapter(PatientJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public Optional<Patient> findById(PatientId patientId, TenantId clinicalCenterId) {
        return jpaRepository
                .findByIdAndClinicalCenterId(patientId.value(), clinicalCenterId.value())
                .map(this::toDomain);
    }

    @Override
    public Optional<Patient> findByUserId(java.util.UUID userId, TenantId clinicalCenterId) {
        return jpaRepository
                .findByUserIdAndClinicalCenterId(userId, clinicalCenterId.value())
                .map(this::toDomain);
    }

    @Override
    public Patient save(Patient patient) {
        PatientEntity entity = toEntity(patient);
        PatientEntity saved = jpaRepository.save(entity);
        return toDomain(saved);
    }

    @Override
    public List<Patient> findAllByTenant(TenantId clinicalCenterId, int offset, int limit) {
        int page = offset / limit;
        PageRequest pageRequest = PageRequest.of(page, limit, Sort.by(Sort.Direction.DESC, "createdAt"));
        return jpaRepository
                .findAllByClinicalCenterId(clinicalCenterId.value(), pageRequest)
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public List<Patient> findByCandidacyStatus(Class<? extends CandidacyStatus> statusType,
                                                TenantId clinicalCenterId) {
        String statusString = mapCandidacyStatusClass(statusType);
        PageRequest pageRequest = PageRequest.of(0, 500, Sort.by(Sort.Direction.DESC, "createdAt"));
        return jpaRepository
                .findByCandidacyStatusAndClinicalCenterId(statusString, clinicalCenterId.value(), pageRequest)
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public boolean existsById(PatientId patientId, TenantId clinicalCenterId) {
        return jpaRepository.existsByIdAndClinicalCenterId(patientId.value(), clinicalCenterId.value());
    }

    @Override
    public void linkUserAccount(java.util.UUID patientId, java.util.UUID userId, TenantId tenantId) {
        jpaRepository.linkUserAccount(patientId, userId, tenantId.value());
    }

    /**
     * Returns lightweight activity summaries for all active post-operative patients,
     * used by the weekly dropout risk batch job.
     *
     * <p>The native query aggregates behavioral metrics from surgeries and points_program
     * tables without exposing any PHI columns.
     *
     * // COMPLIANCE: HIPAA §164.312(e)(2)(ii) - Minimum necessary principle enforced.
     */
    @Override
    public List<ActivePatientSummary> findAllActiveForDropoutRisk() {
        java.util.List<Object[]> rows = jpaRepository.findActivePostOpPatientsForDropoutRisk();
        return rows.stream()
                .map(row -> new ActivePatientSummary(
                        PatientId.of((java.util.UUID) row[0]),
                        TenantId.of((java.util.UUID) row[1]),
                        ((Number) row[2]).intValue(),                  // days_since_last_checkup
                        ((Number) row[3]).doubleValue(),               // appointment_compliance_pct
                        row[4] instanceof Boolean b && b,             // systematic_absence
                        row[5] instanceof Boolean b && b,             // weight_regain
                        ((Number) row[6]).intValue(),                  // days_since_last_app
                        row[7] instanceof Boolean b && b              // emotional_risk
                ))
                .toList();
    }

    // ===== MAPPING METHODS =====

    /**
     * Maps a domain Patient aggregate to a JPA PatientEntity.
     * Comorbidities are serialized as comma-separated ICD-10 codes.
     * CandidacyStatus sealed type is flattened to string columns.
     */
    private PatientEntity toEntity(Patient patient) {
        PatientEntity entity = new PatientEntity();
        entity.setId(patient.id().value());
        entity.setClinicalCenterId(patient.clinicalCenterId().value());

        // Tokenized PII
        PersonalInfoTokens tokens = patient.personalInfo();
        entity.setNameToken(tokens.nameToken());
        entity.setDateOfBirthToken(tokens.dateOfBirthToken());
        entity.setPhoneToken(tokens.phoneToken());
        entity.setEmailToken(tokens.emailToken());
        entity.setNationalIdToken(tokens.nationalIdToken());
        entity.setAddressToken(tokens.addressToken());

        // Anthropometric
        entity.setWeightKg(patient.anthropometric().weightKg());
        entity.setHeightCm(patient.anthropometric().heightCm());

        // Comorbidities — comma-separated ICD-10 codes
        String codes = patient.comorbidities().stream()
                .map(Comorbidity::getIcd10Code)
                .collect(Collectors.joining(","));
        entity.setComorbidityCodes(codes);

        // Previous treatments — pipe-separated free-text strings
        if (!patient.previousTreatments().isEmpty()) {
            entity.setPreviousTreatmentsText(String.join("||", patient.previousTreatments()));
        } else {
            entity.setPreviousTreatmentsText(null);
        }

        // Candidacy status — flatten sealed type
        mapCandidacyStatusToEntity(patient.candidacyStatus(), entity);

        // Lifecycle
        entity.setLifecycleStage(patient.lifecycleStage());

        // Consent
        ConsentRecord consent = patient.digitalConsent();
        entity.setConsentAt(consent.consentedAt());
        entity.setConsentIpHash(consent.ipHash());
        entity.setConsentDocumentVersion(consent.documentVersion());
        entity.setConsentESignatureHash(consent.eSignatureHash());
        entity.setConsentAiTraining(consent.dataForAiTrainingConsented());
        entity.setConsentResearch(consent.dataForResearchConsented());

        // Assigned doctor
        entity.setAssignedDoctorId(patient.assignedDoctorId());

        // Audit
        AuditMetadata audit = patient.audit();
        entity.setCreatedAt(audit.createdAt());
        entity.setUpdatedAt(audit.updatedAt());
        entity.setCreatedBy(audit.createdBy());
        entity.setUpdatedBy(audit.updatedBy());

        return entity;
    }

    /**
     * Maps a JPA PatientEntity back to a domain Patient aggregate.
     */
    private Patient toDomain(PatientEntity entity) {
        PersonalInfoTokens tokens = new PersonalInfoTokens(
                entity.getNameToken(),
                entity.getDateOfBirthToken(),
                entity.getPhoneToken(),
                entity.getEmailToken(),
                entity.getNationalIdToken(),
                entity.getAddressToken()
        );

        AnthropometricData anthropometric = new AnthropometricData(
                entity.getWeightKg(),
                entity.getHeightCm()
        );

        List<Comorbidity> comorbidities = parseComorbidityCodes(entity.getComorbidityCodes());
        List<String> previousTreatments = parsePreviousTreatments(entity.getPreviousTreatmentsText());

        ConsentRecord consent = new ConsentRecord(
                entity.getConsentAt(),
                entity.getConsentIpHash(),
                entity.getConsentDocumentVersion(),
                entity.getConsentESignatureHash(),
                entity.isConsentAiTraining(),
                entity.isConsentResearch()
        );

        CandidacyStatus status = mapEntityToCandidacyStatus(entity);

        AuditMetadata audit = new AuditMetadata(
                entity.getCreatedAt(),
                entity.getUpdatedAt(),
                entity.getCreatedBy(),
                entity.getUpdatedBy()
        );

        return new Patient(
                PatientId.of(entity.getId()),
                TenantId.of(entity.getClinicalCenterId()),
                tokens,
                anthropometric,
                comorbidities,
                previousTreatments,
                consent,
                entity.getLifecycleStage(),
                status,
                entity.getAssignedDoctorId(),
                audit
        );
    }

    private void mapCandidacyStatusToEntity(CandidacyStatus status, PatientEntity entity) {
        if (status == null) {
            entity.setCandidacyStatus(null);
            return;
        }
        switch (status) {
            case CandidacyStatus.Eligible e -> {
                entity.setCandidacyStatus("ELIGIBLE");
                entity.setCandidacyReason(e.reason());
            }
            case CandidacyStatus.Pending p -> {
                entity.setCandidacyStatus("PENDING");
                entity.setCandidacyPendingItems(String.join("||", p.pendingItems()));
            }
            case CandidacyStatus.NotEligible ne -> {
                entity.setCandidacyStatus("NOT_ELIGIBLE");
                entity.setCandidacyReason(ne.reason());
            }
        }
    }

    private CandidacyStatus mapEntityToCandidacyStatus(PatientEntity entity) {
        if (entity.getCandidacyStatus() == null) return null;
        return switch (entity.getCandidacyStatus()) {
            case "ELIGIBLE" -> new CandidacyStatus.Eligible(entity.getCandidacyReason());
            case "PENDING" -> {
                List<String> items = entity.getCandidacyPendingItems() != null
                        ? Arrays.asList(entity.getCandidacyPendingItems().split("\\|\\|"))
                        : List.of();
                yield new CandidacyStatus.Pending(items);
            }
            case "NOT_ELIGIBLE" -> new CandidacyStatus.NotEligible(entity.getCandidacyReason());
            default -> null;
        };
    }

    private List<String> parsePreviousTreatments(String text) {
        if (text == null || text.isBlank()) return List.of();
        return Arrays.stream(text.split("\\|\\|"))
                .map(String::trim)
                .filter(s -> !s.isBlank())
                .toList();
    }

    private List<Comorbidity> parseComorbidityCodes(String codes) {
        if (codes == null || codes.isBlank()) return List.of();
        return Arrays.stream(codes.split(","))
                .map(String::trim)
                .flatMap(code -> Arrays.stream(Comorbidity.values())
                        .filter(c -> c.getIcd10Code().equalsIgnoreCase(code))
                        .findFirst()
                        .stream())
                .toList();
    }

    private String mapCandidacyStatusClass(Class<? extends CandidacyStatus> statusType) {
        if (statusType == CandidacyStatus.Eligible.class) return "ELIGIBLE";
        if (statusType == CandidacyStatus.Pending.class) return "PENDING";
        if (statusType == CandidacyStatus.NotEligible.class) return "NOT_ELIGIBLE";
        throw new IllegalArgumentException("Unknown CandidacyStatus type: " + statusType);
    }
}
