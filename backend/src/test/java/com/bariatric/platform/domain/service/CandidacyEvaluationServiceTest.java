package com.bariatric.platform.domain.service;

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
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.List;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

/**
 * Unit tests for IFSO 2022 candidacy evaluation rules.
 *
 * <p>No Spring context — pure domain logic testing with JUnit 5 + AssertJ.
 * Tests validate that every clinical rule in the IFSO 2022 guidelines is
 * correctly implemented by the domain service.
 */
@DisplayName("CandidacyEvaluationService — IFSO 2022 Rules")
class CandidacyEvaluationServiceTest {

    private CandidacyEvaluationService service;

    @BeforeEach
    void setUp() {
        service = new CandidacyEvaluationService();
    }

    // =========================================================================
    // ABSOLUTE INDICATION: BMI >= 40
    // =========================================================================

    @Nested
    @DisplayName("Absolute Indication (BMI >= 40)")
    class AbsoluteIndicationTests {

        @Test
        @DisplayName("BMI exactly 40 should return Pending with mandatory workup")
        void bmiExactly40_shouldReturnPending() {
            Patient patient = buildPatient(new BigDecimal("100"), new BigDecimal("158.1"), List.of());

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
            CandidacyStatus.Pending pending = (CandidacyStatus.Pending) result;
            assertThat(pending.pendingItems()).isNotEmpty();
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Cardiologist"));
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Psychological"));
        }

        @Test
        @DisplayName("BMI 45 (severe obesity) should return Pending with mandatory workup")
        void bmi45_shouldReturnPending() {
            Patient patient = buildPatient(new BigDecimal("130"), new BigDecimal("170"), List.of());

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
            CandidacyStatus.Pending pending = (CandidacyStatus.Pending) result;
            assertThat(pending.pendingItems()).hasSize(9); // 9 mandatory items, no comorbidities
        }

        @Test
        @DisplayName("BMI 40 with OSA should add polysomnography to workup")
        void bmi40WithOsa_shouldRequirePolysomnography() {
            Patient patient = buildPatient(new BigDecimal("105"), new BigDecimal("162"),
                    List.of(Comorbidity.OBSTRUCTIVE_SLEEP_APNEA));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
            CandidacyStatus.Pending pending = (CandidacyStatus.Pending) result;
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Polysomnography"));
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("CPAP"));
        }

        @Test
        @DisplayName("BMI 42 with cardiac comorbidity should require echocardiogram")
        void bmi42WithCardiacComorbidity_shouldRequireEchocardiogram() {
            Patient patient = buildPatient(new BigDecimal("118"), new BigDecimal("167"),
                    List.of(Comorbidity.CORONARY_HEART_DISEASE));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
            CandidacyStatus.Pending pending = (CandidacyStatus.Pending) result;
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Echocardiogram"));
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("nuclear perfusion"));
        }

        @Test
        @DisplayName("BMI 41 with NASH should require hepatology evaluation")
        void bmi41WithNash_shouldRequireHepatologyEvaluation() {
            Patient patient = buildPatient(new BigDecimal("110"), new BigDecimal("163"),
                    List.of(Comorbidity.NON_ALCOHOLIC_STEATOHEPATITIS));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
            CandidacyStatus.Pending pending = (CandidacyStatus.Pending) result;
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Hepatology"));
        }

        @Test
        @DisplayName("BMI 40 with T2DM should require HbA1c and endocrinology")
        void bmi40WithDiabetes_shouldRequireEndocrinologyClearance() {
            Patient patient = buildPatient(new BigDecimal("100"), new BigDecimal("158.1"),
                    List.of(Comorbidity.DIABETES_MELLITUS_TYPE2));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
            CandidacyStatus.Pending pending = (CandidacyStatus.Pending) result;
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("HbA1c"));
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Endocrinology"));
        }

        @Test
        @DisplayName("BMI 40 with psychiatric comorbidity should require psychiatry")
        void bmi40WithDepression_shouldRequirePsychiatryEvaluation() {
            Patient patient = buildPatient(new BigDecimal("100"), new BigDecimal("158.1"),
                    List.of(Comorbidity.DEPRESSION));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
            CandidacyStatus.Pending pending = (CandidacyStatus.Pending) result;
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Psychiatry"));
        }
    }

    // =========================================================================
    // BORDERLINE RANGE: BMI 35-40
    // =========================================================================

    @Nested
    @DisplayName("Borderline Range (BMI 35-40) — Requires Qualifying Comorbidity")
    class BorderlineRangeTests {

        @Test
        @DisplayName("BMI 37 without comorbidities should return NotEligible")
        void bmi37WithoutComorbidities_shouldReturnNotEligible() {
            Patient patient = buildPatient(new BigDecimal("100"), new BigDecimal("164"), List.of());

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.NotEligible.class);
            CandidacyStatus.NotEligible notEligible = (CandidacyStatus.NotEligible) result;
            assertThat(notEligible.reason()).contains("qualifying comorbidity");
        }

        @Test
        @DisplayName("BMI 35 with HTA should return Pending")
        void bmi35WithHta_shouldReturnPending() {
            Patient patient = buildPatient(new BigDecimal("95"), new BigDecimal("164"),
                    List.of(Comorbidity.HYPERTENSION));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
        }

        @Test
        @DisplayName("BMI 38 with T2DM should return Pending")
        void bmi38WithDiabetes_shouldReturnPending() {
            Patient patient = buildPatient(new BigDecimal("102"), new BigDecimal("164"),
                    List.of(Comorbidity.DIABETES_MELLITUS_TYPE2));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
        }

        @Test
        @DisplayName("BMI 36 with only psychiatric comorbidity (Depression) should return NotEligible")
        void bmi36WithOnlyDepression_shouldReturnNotEligible() {
            // Depression does NOT qualify for borderline BMI candidacy on its own
            Patient patient = buildPatient(new BigDecimal("97"), new BigDecimal("164"),
                    List.of(Comorbidity.DEPRESSION));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.NotEligible.class);
        }

        @Test
        @DisplayName("BMI 39 with OSA should return Pending with OSA-specific workup")
        void bmi39WithOsa_shouldReturnPendingWithOsaWorkup() {
            Patient patient = buildPatient(new BigDecimal("105"), new BigDecimal("164"),
                    List.of(Comorbidity.OBSTRUCTIVE_SLEEP_APNEA));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
            CandidacyStatus.Pending pending = (CandidacyStatus.Pending) result;
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Polysomnography"));
        }

        @Test
        @DisplayName("BMI exactly 35 with NASH should return Pending")
        void bmiExactly35WithNash_shouldReturnPending() {
            Patient patient = buildPatient(new BigDecimal("94.5"), new BigDecimal("164"),
                    List.of(Comorbidity.NON_ALCOHOLIC_STEATOHEPATITIS));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
        }
    }

    // =========================================================================
    // EXCEPTIONAL RANGE: BMI 30-35 (Only T2DM qualifies)
    // =========================================================================

    @Nested
    @DisplayName("Exceptional Range (BMI 30-35) — Only T2DM Qualifies")
    class ExceptionalRangeTests {

        @Test
        @DisplayName("BMI 32 with T2DM should return Pending (metabolic surgery)")
        void bmi32WithDiabetes_shouldReturnPending() {
            Patient patient = buildPatient(new BigDecimal("86"), new BigDecimal("164"),
                    List.of(Comorbidity.DIABETES_MELLITUS_TYPE2));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
            CandidacyStatus.Pending pending = (CandidacyStatus.Pending) result;
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Endocrinology"));
        }

        @Test
        @DisplayName("BMI 33 with HTA only (no T2DM) should return NotEligible")
        void bmi33WithHtaNoT2dm_shouldReturnNotEligible() {
            Patient patient = buildPatient(new BigDecimal("89"), new BigDecimal("164"),
                    List.of(Comorbidity.HYPERTENSION));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.NotEligible.class);
            CandidacyStatus.NotEligible notEligible = (CandidacyStatus.NotEligible) result;
            assertThat(notEligible.reason()).contains("Type 2 Diabetes");
        }

        @Test
        @DisplayName("BMI 30 exactly with T2DM should return Pending")
        void bmiExactly30WithT2dm_shouldReturnPending() {
            Patient patient = buildPatient(new BigDecimal("80.5"), new BigDecimal("164"),
                    List.of(Comorbidity.DIABETES_MELLITUS_TYPE2));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
        }

        @Test
        @DisplayName("BMI 34 without any comorbidity should return NotEligible")
        void bmi34WithoutComorbidity_shouldReturnNotEligible() {
            Patient patient = buildPatient(new BigDecimal("91.5"), new BigDecimal("164"), List.of());

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.NotEligible.class);
        }
    }

    // =========================================================================
    // BELOW THRESHOLD: BMI < 30
    // =========================================================================

    @Nested
    @DisplayName("Below Surgical Threshold (BMI < 30)")
    class BelowThresholdTests {

        @Test
        @DisplayName("BMI 29 should always return NotEligible regardless of comorbidities")
        void bmi29_shouldAlwaysReturnNotEligible() {
            Patient patient = buildPatient(new BigDecimal("78"), new BigDecimal("164"),
                    List.of(Comorbidity.DIABETES_MELLITUS_TYPE2, Comorbidity.HYPERTENSION));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.NotEligible.class);
            CandidacyStatus.NotEligible notEligible = (CandidacyStatus.NotEligible) result;
            assertThat(notEligible.reason()).contains("below the minimum");
        }

        @Test
        @DisplayName("BMI 20 should return NotEligible")
        void bmi20_shouldReturnNotEligible() {
            Patient patient = buildPatient(new BigDecimal("53.8"), new BigDecimal("164"), List.of());

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.NotEligible.class);
        }
    }

    // =========================================================================
    // MULTIPLE COMORBIDITIES
    // =========================================================================

    @Nested
    @DisplayName("Multiple Comorbidities — Combined Workup Requirements")
    class MultipleComorbidityTests {

        @Test
        @DisplayName("BMI 40 with OSA + cardiac comorbidity should require both polysomnography and echocardiogram")
        void bmi40WithOsaAndCardiac_shouldRequireBothWorkups() {
            Patient patient = buildPatient(new BigDecimal("108"), new BigDecimal("164"),
                    List.of(Comorbidity.OBSTRUCTIVE_SLEEP_APNEA, Comorbidity.CORONARY_HEART_DISEASE));

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
            CandidacyStatus.Pending pending = (CandidacyStatus.Pending) result;
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Polysomnography"));
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Echocardiogram"));
        }

        @Test
        @DisplayName("BMI 42 with all major comorbidities should produce comprehensive workup")
        void bmi42WithAllComorbidities_shouldProduceComprehensiveWorkup() {
            List<Comorbidity> allComorbidities = List.of(
                    Comorbidity.DIABETES_MELLITUS_TYPE2,
                    Comorbidity.HYPERTENSION,
                    Comorbidity.OBSTRUCTIVE_SLEEP_APNEA,
                    Comorbidity.NON_ALCOHOLIC_STEATOHEPATITIS,
                    Comorbidity.DEPRESSION
            );
            Patient patient = buildPatient(new BigDecimal("114"), new BigDecimal("164"), allComorbidities);

            CandidacyStatus result = service.evaluate(patient);

            assertThat(result).isInstanceOf(CandidacyStatus.Pending.class);
            CandidacyStatus.Pending pending = (CandidacyStatus.Pending) result;
            // Should have mandatory + all conditional items
            assertThat(pending.pendingItems().size()).isGreaterThan(12);
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("HbA1c"));
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Polysomnography"));
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Hepatology"));
            assertThat(pending.pendingItems()).anyMatch(item -> item.contains("Psychiatry"));
        }
    }

    // =========================================================================
    // HELPER METHODS
    // =========================================================================

    private Patient buildPatient(BigDecimal weightKg, BigDecimal heightCm,
                                  List<Comorbidity> comorbidities) {
        AnthropometricData anthropometric = new AnthropometricData(weightKg, heightCm);
        PersonalInfoTokens tokens = new PersonalInfoTokens(
                "tkn_test", "tkn_dob", "tkn_phone", "tkn_email", "tkn_id", null);
        ConsentRecord consent = ConsentRecord.minimal(
                Instant.now(), "testhash", "v1.0", "sighash");
        AuditMetadata audit = AuditMetadata.created(UUID.randomUUID());

        return new Patient(
                PatientId.generate(),
                TenantId.generate(),
                tokens,
                anthropometric,
                comorbidities,
                List.of(),           // previousTreatments
                consent,
                PatientLifecycleStage.REGISTRATION,
                null,                // candidacyStatus
                null,                // assignedDoctorId
                audit
        );
    }
}
