package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.request.SelfRegisterPatientRequest;
import com.bariatric.platform.application.dto.response.PatientResponse;
import com.bariatric.platform.application.mapper.PatientMapper;
import com.bariatric.platform.application.usecase.SelfRegisterPatientUseCase;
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
 * Use case interactor for patient self-registration via the mobile app.
 *
 * <p>Key differences from {@link RegisterPatientInteractor} (doctor-side):
 * <ul>
 *   <li>userId is automatically extracted from the JWT {@code sub} claim, not from
 *       a request field</li>
 *   <li>Email, nationalId, and e-signature hash are not collected — placeholder
 *       tokens are stored instead</li>
 *   <li>After persisting, {@code linkUserAccount()} is called to link the patient
 *       row to the authenticated user, enabling {@code GET /patients/me}</li>
 * </ul>
 *
 * // SECURITY: userId comes from JWT, never from the request body
 * // COMPLIANCE: HIPAA — placeholder tokens are still vault-protected opaque strings
 */
public class SelfRegisterPatientInteractor implements SelfRegisterPatientUseCase {

    private static final Logger log = LoggerFactory.getLogger(SelfRegisterPatientInteractor.class);

    /** Token placeholder for PII fields not collected during mobile self-registration. */
    private static final String PLACEHOLDER = "NOT_PROVIDED";
    private static final String SELF_CONSENT_VERSION = "self-consent-1.0";

    private final PatientRepository patientRepository;
    private final TokenizationPort tokenizationPort;
    private final AuditLogPort auditLogPort;
    private final PatientMapper patientMapper;

    public SelfRegisterPatientInteractor(PatientRepository patientRepository,
                                          TokenizationPort tokenizationPort,
                                          AuditLogPort auditLogPort,
                                          PatientMapper patientMapper) {
        this.patientRepository = patientRepository;
        this.tokenizationPort = tokenizationPort;
        this.auditLogPort = auditLogPort;
        this.patientMapper = patientMapper;
    }

    @Override
    @Transactional
    public PatientResponse selfRegister(SelfRegisterPatientRequest request) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        UUID authenticatedUserId = extractAuthenticatedUserId();

        log.info("Patient self-registration for tenant={} by userId={}", tenantId, authenticatedUserId);

        // Tokenize PII — use PLACEHOLDER for fields not collected in the mobile form.
        // SECURITY: Placeholders are still vault-protected; they prevent the
        // PatientEntity from holding any NULL token columns.
        // COMPLIANCE: HIPAA — even placeholder text passes through the vault
        String nameToken    = tokenizationPort.tokenize(request.name());
        String dobToken     = tokenizationPort.tokenize(
                request.dateOfBirth() != null && !request.dateOfBirth().isBlank()
                        ? request.dateOfBirth() : PLACEHOLDER);
        String phoneToken   = tokenizationPort.tokenize(
                request.phone() != null && !request.phone().isBlank()
                        ? request.phone() : PLACEHOLDER);
        String emailToken      = tokenizationPort.tokenize(PLACEHOLDER);
        String nationalIdToken = tokenizationPort.tokenize(PLACEHOLDER);

        PersonalInfoTokens tokens = new PersonalInfoTokens(
                nameToken, dobToken, phoneToken, emailToken, nationalIdToken, null);

        AnthropometricData anthropometric = new AnthropometricData(
                request.weightKg(), request.heightCm());

        String ipHash = org.slf4j.MDC.get("ipHash");
        if (ipHash == null) ipHash = "self-registration";

        // Use a deterministic e-signature hash derived from userId (no raw signature collected)
        String eSignatureHash = "self-consent-" + authenticatedUserId.toString().replace("-", "");

        ConsentRecord consent = new ConsentRecord(
                Instant.now(),
                ipHash,
                SELF_CONSENT_VERSION,
                eSignatureHash,
                request.consentAccepted(),
                request.privacyAccepted()
        );

        PatientId newPatientId = PatientId.generate();
        AuditMetadata audit = AuditMetadata.created(authenticatedUserId);

        List<Comorbidity> comorbidities = parseComorbidities(request.comorbidities());

        List<String> previousTreatments = request.previousTreatments() != null
                ? request.previousTreatments()
                : List.of();

        UUID assignedDoctorId = parseUuid(request.assignedDoctorId());

        Patient patient = new Patient(
                newPatientId,
                tenantId,
                tokens,
                anthropometric,
                comorbidities,
                previousTreatments,
                consent,
                PatientLifecycleStage.REGISTRATION,
                null, // candidacy evaluated separately
                assignedDoctorId,
                audit
        );

        // Persist the patient record
        Patient savedPatient = patientRepository.save(patient);

        // CRITICAL: Link this patient record to the authenticated user account.
        // Without this step, GET /patients/me returns 404 and the mobile app
        // will trigger the registration loop on every login.
        patientRepository.linkUserAccount(newPatientId.value(), authenticatedUserId, tenantId);
        log.info("Patient {} linked to user account {}", newPatientId, authenticatedUserId);

        auditLogPort.log(
                authenticatedUserId,
                tenantId.value(),
                "SELF_REGISTER_PATIENT",
                "Patient",
                newPatientId.toString(),
                ipHash,
                Instant.now()
        );

        log.info("Patient self-registration complete: id={}, tenant={}", newPatientId, tenantId);

        return patientMapper.toResponse(savedPatient, authenticatedUserId.toString());
    }

    // ===== HELPERS =====

    private List<Comorbidity> parseComorbidities(List<String> icd10Codes) {
        if (icd10Codes == null || icd10Codes.isEmpty()) return List.of();
        return icd10Codes.stream()
                .flatMap(code -> Arrays.stream(Comorbidity.values())
                        .filter(c -> c.getIcd10Code().equalsIgnoreCase(code))
                        .findFirst()
                        .stream())
                .toList();
    }

    private UUID parseUuid(String value) {
        if (value == null || value.isBlank()) return null;
        try {
            return UUID.fromString(value);
        } catch (IllegalArgumentException e) {
            log.warn("Invalid UUID format for assignedDoctorId: '{}'", value);
            return null;
        }
    }

    private UUID extractAuthenticatedUserId() {
        var authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication == null || !authentication.isAuthenticated()) {
            throw new IllegalStateException("No authenticated user in security context");
        }
        return UUID.fromString(authentication.getName());
    }
}
