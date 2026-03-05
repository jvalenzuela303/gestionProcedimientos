package com.bariatric.platform.infrastructure.fhir;

import com.bariatric.platform.domain.model.patient.Comorbidity;
import com.bariatric.platform.domain.model.patient.Patient;
import org.hl7.fhir.r4.model.CodeableConcept;
import org.hl7.fhir.r4.model.Coding;
import org.hl7.fhir.r4.model.DecimalType;
import org.hl7.fhir.r4.model.Extension;
import org.hl7.fhir.r4.model.Identifier;
import org.hl7.fhir.r4.model.Meta;
import org.hl7.fhir.r4.model.StringType;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import java.util.Date;

/**
 * FHIR R4 mapper for the bariatric {@link Patient} domain model.
 *
 * <p>Maps the patient domain record to a FHIR R4 {@code Patient} resource,
 * including bariatric-specific extensions for BMI, candidacy status, and
 * lifecycle stage. These extensions follow the bariatric platform's FHIR
 * profile base URL: {@code http://bariatric.platform/fhir/StructureDefinition/}.
 *
 * <p>Personal information (name, DOB, contact) is obtained from detokenized
 * values and mapped to the standard FHIR Patient elements. Tokenized fields
 * are NOT included — the mapper expects detokenized data to be provided by the
 * calling service via a separate vault lookup.
 *
 * <p>FHIR identifiers:
 * <ul>
 *   <li>MRN (Medical Record Number): {@code urn:bariatric:patient} system</li>
 *   <li>Clinical Center: {@code urn:bariatric:clinical-center} system</li>
 * </ul>
 *
 * // COMPLIANCE: HIPAA §164.312(e)(1) — FHIR resources containing PHI must only
 *                be served through authenticated endpoints with audit logging.
 *                The caller is responsible for ensuring proper access control.
 * // COMPLIANCE: GDPR Art. 25 — Data minimization: only clinically necessary
 *                fields are included in the FHIR resource export.
 */
@Component
public class PatientFhirMapper implements FhirMapper<Patient, org.hl7.fhir.r4.model.Patient> {

    private static final Logger log = LoggerFactory.getLogger(PatientFhirMapper.class);

    // Bariatric platform FHIR extension URLs
    private static final String EXT_BASE = "http://bariatric.platform/fhir/StructureDefinition/";
    private static final String EXT_BMI = EXT_BASE + "bmi";
    private static final String EXT_CANDIDACY_STATUS = EXT_BASE + "candidacy-status";
    private static final String EXT_LIFECYCLE_STAGE = EXT_BASE + "lifecycle-stage";
    private static final String EXT_COMORBIDITY_COUNT = EXT_BASE + "comorbidity-count";

    // Standard system URLs
    private static final String SYSTEM_PATIENT_MRN = "urn:bariatric:patient";
    private static final String SYSTEM_CLINICAL_CENTER = "urn:bariatric:clinical-center";
    private static final String SYSTEM_SNOMED = "http://snomed.info/sct";
    private static final String SYSTEM_ICD10 = "http://hl7.org/fhir/sid/icd-10";

    // SNOMED codes for BMI observation
    private static final String SNOMED_BMI_CODE = "60621009";
    private static final String SNOMED_BMI_DISPLAY = "Body mass index";

    /**
     * Maps a bariatric {@link Patient} domain record to a FHIR R4 Patient resource.
     *
     * <p>The mapping preserves:
     * <ul>
     *   <li>Patient identifier (MRN via bariatric system)</li>
     *   <li>Clinical center identifier (tenant reference)</li>
     *   <li>Active status (always true — inactive patients are not exported)</li>
     *   <li>BMI extension (clinical value, not PHI per HIPAA Safe Harbor)</li>
     *   <li>Candidacy status extension</li>
     *   <li>Lifecycle stage extension</li>
     *   <li>Comorbidity conditions as FHIR conditions list</li>
     * </ul>
     *
     * <p>PHI fields (name, DOB, contact) are intentionally omitted — they must
     * be added by a separate service that calls the vault for detokenization.
     *
     * @param patient the domain Patient aggregate
     * @return a FHIR R4 Patient resource
     */
    @Override
    public org.hl7.fhir.r4.model.Patient toFhir(Patient patient) {
        if (patient == null) {
            throw new FhirMappingException("Cannot map null Patient to FHIR resource");
        }

        org.hl7.fhir.r4.model.Patient fhirPatient = new org.hl7.fhir.r4.model.Patient();

        // Set resource metadata
        Meta meta = new Meta();
        meta.setLastUpdated(new Date());
        meta.addProfile("http://bariatric.platform/fhir/StructureDefinition/BariatricPatient");
        fhirPatient.setMeta(meta);

        // Set logical ID (synthetic UUID — safe to expose)
        fhirPatient.setId(patient.id().toString());

        // Identifier: bariatric MRN
        Identifier mrnIdentifier = new Identifier();
        mrnIdentifier.setSystem(SYSTEM_PATIENT_MRN);
        mrnIdentifier.setValue(patient.id().toString());
        mrnIdentifier.setUse(Identifier.IdentifierUse.OFFICIAL);
        fhirPatient.addIdentifier(mrnIdentifier);

        // Identifier: clinical center (tenant)
        Identifier centerIdentifier = new Identifier();
        centerIdentifier.setSystem(SYSTEM_CLINICAL_CENTER);
        centerIdentifier.setValue(patient.clinicalCenterId().toString());
        centerIdentifier.setUse(Identifier.IdentifierUse.SECONDARY);
        fhirPatient.addIdentifier(centerIdentifier);

        // Active status — true for all patients returned via FHIR API
        fhirPatient.setActive(true);

        // Extension: BMI (clinical value — not PHI per HIPAA Safe Harbor)
        if (patient.anthropometric() != null && patient.anthropometric().bmi() != null) {
            Extension bmiExtension = new Extension();
            bmiExtension.setUrl(EXT_BMI);
            bmiExtension.setValue(new DecimalType(patient.anthropometric().bmi()));
            fhirPatient.addExtension(bmiExtension);
        }

        // Extension: candidacy status
        if (patient.candidacyStatus() != null) {
            Extension candidacyExtension = new Extension();
            candidacyExtension.setUrl(EXT_CANDIDACY_STATUS);
            String statusCode = patient.candidacyStatus().getClass().getSimpleName();
            candidacyExtension.setValue(new StringType(statusCode));
            fhirPatient.addExtension(candidacyExtension);
        }

        // Extension: lifecycle stage
        if (patient.lifecycleStage() != null) {
            Extension lifecycleExtension = new Extension();
            lifecycleExtension.setUrl(EXT_LIFECYCLE_STAGE);
            lifecycleExtension.setValue(new StringType(patient.lifecycleStage().name()));
            fhirPatient.addExtension(lifecycleExtension);
        }

        // Extension: comorbidity count (ICD-10 codes in a contained extension)
        if (patient.comorbidities() != null && !patient.comorbidities().isEmpty()) {
            Extension comorbCount = new Extension();
            comorbCount.setUrl(EXT_COMORBIDITY_COUNT);
            comorbCount.setValue(new org.hl7.fhir.r4.model.IntegerType(patient.comorbidities().size()));
            fhirPatient.addExtension(comorbCount);

            // Add each comorbidity as a codeable concept extension
            for (Comorbidity comorbidity : patient.comorbidities()) {
                Extension comorbExtension = new Extension();
                comorbExtension.setUrl(EXT_BASE + "comorbidity");

                CodeableConcept codeableConcept = new CodeableConcept();
                codeableConcept.addCoding(new Coding()
                        .setSystem(SYSTEM_ICD10)
                        .setCode(comorbidity.getIcd10Code())
                        .setDisplay(comorbidity.getClinicalName()));
                codeableConcept.setText(comorbidity.getClinicalName());

                comorbExtension.setValue(codeableConcept);
                fhirPatient.addExtension(comorbExtension);
            }
        }

        log.debug("Patient FHIR resource created: id={} tenant={}",
                patient.id(), patient.clinicalCenterId());

        return fhirPatient;
    }

    /**
     * Maps a FHIR R4 Patient resource back to the domain model.
     *
     * <p>Note: This operation is a minimal reverse mapping, suitable for
     * receiving external FHIR patients and creating local records. Full
     * patient registration should use the dedicated use case with tokenization.
     *
     * @param fhirResource the FHIR Patient resource
     * @return the domain Patient (incomplete — PHI fields will be null)
     * @throws UnsupportedOperationException for this version; use the registration use case instead
     */
    @Override
    public Patient toDomain(org.hl7.fhir.r4.model.Patient fhirResource) {
        // Full inbound FHIR mapping requires vault tokenization — use the RegisterPatientUseCase
        throw new UnsupportedOperationException(
                "Inbound FHIR Patient mapping not supported via this mapper. " +
                "Use RegisterPatientUseCase for patient creation with PHI tokenization.");
    }
}
