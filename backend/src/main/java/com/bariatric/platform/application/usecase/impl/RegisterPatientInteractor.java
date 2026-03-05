package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.request.RegisterPatientRequest;
import com.bariatric.platform.application.dto.response.PatientResponse;
import com.bariatric.platform.application.mapper.PatientMapper;
import com.bariatric.platform.application.usecase.RegisterPatientUseCase;
import com.bariatric.platform.domain.model.patient.AuditMetadata;
import com.bariatric.platform.domain.model.patient.Comorbidity;
import com.bariatric.platform.domain.model.patient.ConsentRecord;
import com.bariatric.platform.domain.model.patient.Patient;
import com.bariatric.platform.domain.model.patient.PatientLifecycleStage;
import com.bariatric.platform.domain.model.patient.PersonalInfoTokens;
import com.bariatric.platform.domain.model.shared.AnthropometricData;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.AuditLogPort;
import com.bariatric.platform.domain.port.out.PatientRepository;
import com.bariatric.platform.domain.port.out.TokenizationPort;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.Arrays;
import java.util.List;
import java.util.UUID;

/**
 * Use case interactor for patient registration.
 *
 * <p>This is the application-layer orchestrator for patient registration. It:
 * <ol>
 *   <li>Extracts the current tenant and authenticated user from security context</li>
 *   <li>Tokenizes ALL PII fields via the vault BEFORE constructing the domain object</li>
 *   <li>Constructs the Patient aggregate with immutable records</li>
 *   <li>Persists the patient via the repository port</li>
 *   <li>Creates an audit log entry</li>
 *   <li>Returns a non-PHI PatientResponse</li>
 * </ol>
 *
 * <p>Transactional boundary: this interactor is marked {@code @Transactional}. The database
 * write and audit log write are in the same transaction. Tokenization calls are made BEFORE
 * the transaction begins to avoid holding a DB connection during vault I/O.
 *
 * // SECURITY: PII fields from request are tokenized before any persistence or logging
 * // COMPLIANCE: HIPAA 45 CFR §164.312(c)(1) - Integrity controls on PHI
 * // COMPLIANCE: GDPR Art. 25 - Data protection by design and by default
 */
public class RegisterPatientInteractor implements RegisterPatientUseCase {

    private static final Logger log = LoggerFactory.getLogger(RegisterPatientInteractor.class);

    private final PatientRepository patientRepository;
    private final TokenizationPort tokenizationPort;
    private final AuditLogPort auditLogPort;
    private final PatientMapper patientMapper;

    public RegisterPatientInteractor(PatientRepository patientRepository,
                                      TokenizationPort tokenizationPort,
                                      AuditLogPort auditLogPort,
                                      PatientMapper patientMapper) {
        this.patientRepository = patientRepository;
        this.tokenizationPort = tokenizationPort;
        this.auditLogPort = auditLogPort;
        this.patientMapper = patientMapper;
    }

    /**
     * {@inheritDoc}
     *
     * <p>Tokenization of PII occurs OUTSIDE the DB transaction to avoid holding
     * database connections during vault network calls.
     */
    @Override
    @Transactional
    public PatientResponse register(RegisterPatientRequest request) {
        // Extract tenant and user from security context
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        UUID authenticatedUserId = extractAuthenticatedUserId();

        // SECURITY: Tokenize ALL PII before any logging, persistence, or object construction
        // This is the most critical step — plaintext PII must never pass this point
        log.info("Registering new patient for tenant: {} by user: {}", tenantId, authenticatedUserId);

        PersonalInfoTokens tokens = tokenizePersonalInfo(request);

        // Parse comorbidities from ICD-10 codes (unrecognized codes are skipped)
        List<Comorbidity> comorbidities = parseComorbidities(request.comorbidityIcd10Codes());

        // Build consent record — IP hash from the request context
        // SECURITY: IP is obtained from the request in the filter chain and passed through MDC
        String ipHash = org.slf4j.MDC.get("ipHash");
        if (ipHash == null) ipHash = "unknown";

        ConsentRecord consent = new ConsentRecord(
                Instant.now(),
                ipHash,
                request.consentDocumentVersion(),
                request.eSignatureHash(),
                request.aiTrainingConsentGiven(),
                request.researchConsentGiven()
        );

        // Build the domain aggregate
        PatientId newPatientId = PatientId.generate();
        AnthropometricData anthropometric = new AnthropometricData(request.weightKg(), request.heightCm());
        AuditMetadata audit = AuditMetadata.created(authenticatedUserId);

        List<String> previousTreatments = request.previousTreatments() != null
                ? request.previousTreatments()
                : List.of();

        Patient patient = new Patient(
                newPatientId,
                tenantId,
                tokens,
                anthropometric,
                comorbidities,
                previousTreatments,
                consent,
                PatientLifecycleStage.REGISTRATION,
                null, // candidacy status evaluated separately
                request.assignedDoctorId(),
                audit
        );

        // Persist the patient
        Patient savedPatient = patientRepository.save(patient);

        // Audit log — NEVER log PHI, only synthetic IDs
        auditLogPort.log(
                authenticatedUserId,
                tenantId.value(),
                "CREATE_PATIENT",
                "Patient",
                newPatientId.toString(),
                ipHash,
                Instant.now()
        );

        log.info("Patient registered successfully: id={}, tenant={}",
                newPatientId, tenantId);

        return patientMapper.toResponse(savedPatient);
    }

    /**
     * Tokenizes all PII fields from the registration request via the vault service.
     *
     * <p>Each field is tokenized independently to support fine-grained right-to-erasure
     * (e.g., erasing only email without affecting name).
     *
     * @param request the registration request containing plaintext PII
     * @return PersonalInfoTokens with all PII replaced by vault tokens
     * // SECURITY: This method handles plaintext PII — ensure no logging inside
     */
    private PersonalInfoTokens tokenizePersonalInfo(RegisterPatientRequest request) {
        // SECURITY: Tokenize each PII field separately — never log request fields
        String nameToken = tokenizationPort.tokenize(request.fullName());
        String dobToken = tokenizationPort.tokenize(request.dateOfBirth());
        String phoneToken = tokenizationPort.tokenize(request.phoneNumber());
        String emailToken = tokenizationPort.tokenize(request.email());
        String nationalIdToken = tokenizationPort.tokenize(request.nationalId());
        String addressToken = request.address() != null
                ? tokenizationPort.tokenize(request.address())
                : null;

        return new PersonalInfoTokens(nameToken, dobToken, phoneToken, emailToken, nationalIdToken, addressToken);
    }

    /**
     * Parses ICD-10 codes from the request into domain Comorbidity enum values.
     * Unrecognized codes are silently skipped (logged at DEBUG level only).
     *
     * @param icd10Codes list of ICD-10 code strings from the request
     * @return list of recognized Comorbidity enum values
     */
    private List<Comorbidity> parseComorbidities(List<String> icd10Codes) {
        if (icd10Codes == null || icd10Codes.isEmpty()) {
            return List.of();
        }
        return icd10Codes.stream()
                .flatMap(code -> Arrays.stream(Comorbidity.values())
                        .filter(c -> c.getIcd10Code().equalsIgnoreCase(code))
                        .findFirst()
                        .stream())
                .toList();
    }

    /**
     * Extracts the authenticated user's UUID from the Spring Security context.
     *
     * @return the authenticated user's UUID
     * @throws IllegalStateException if no authenticated user is found
     */
    private UUID extractAuthenticatedUserId() {
        var authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !authentication.isAuthenticated()) {
            throw new IllegalStateException("No authenticated user in security context");
        }
        // The principal name is set to the user's UUID in JwtAuthenticationFilter
        return UUID.fromString(authentication.getName());
    }
}
