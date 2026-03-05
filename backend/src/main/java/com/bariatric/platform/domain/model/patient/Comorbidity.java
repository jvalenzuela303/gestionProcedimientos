package com.bariatric.platform.domain.model.patient;

/**
 * Enumeration of comorbidities relevant to bariatric surgical candidacy evaluation,
 * mapped to their ICD-10-CM codes for clinical record interoperability.
 *
 * <p>According to IFSO 2022 guidelines, the presence of qualifying comorbidities
 * can lower the BMI threshold for surgical eligibility from 40 to 35 (or 30 for T2DM).
 * This enum provides the clinical classification logic for candidacy evaluation.
 *
 * // COMPLIANCE: ICD-10-CM codes used for FHIR resource mapping and billing interoperability
 */
public enum Comorbidity {

    /**
     * Type 2 Diabetes Mellitus — primary metabolic indication for bariatric surgery
     * even at BMI 30-35 (exceptional metabolic surgery indication per IFSO 2022).
     * ICD-10-CM: E11
     */
    DIABETES_MELLITUS_TYPE2("E11", "Type 2 Diabetes Mellitus", true, true),

    /**
     * Arterial Hypertension — obesity-related hypertension qualifying for BMI 35-40 candidacy.
     * ICD-10-CM: I10
     */
    HYPERTENSION("I10", "Essential (Primary) Hypertension", true, false),

    /**
     * Obstructive Sleep Apnea Syndrome — strongly associated with morbid obesity;
     * qualifies for BMI 35-40 surgical candidacy.
     * ICD-10-CM: G47.33
     */
    OBSTRUCTIVE_SLEEP_APNEA("G47.33", "Obstructive Sleep Apnea (Adult)", true, false),

    /**
     * Coronary Heart Disease — cardiovascular comorbidity qualifying for BMI 35-40 candidacy
     * and requiring cardiology clearance in pre-op workup.
     * ICD-10-CM: I25
     */
    CORONARY_HEART_DISEASE("I25", "Chronic Ischemic Heart Disease", true, false),

    /**
     * Non-Alcoholic SteatoHepatitis — hepatic comorbidity qualifying for BMI 35-40 candidacy.
     * ICD-10-CM: K75.81
     */
    NON_ALCOHOLIC_STEATOHEPATITIS("K75.81", "Nonalcoholic Steatohepatitis (NASH)", true, false),

    /**
     * Obesity Hypoventilation Syndrome (Pickwickian Syndrome) — severe respiratory comorbidity
     * qualifying for BMI 35-40 candidacy.
     * ICD-10-CM: E66.2
     */
    OBESITY_HYPOVENTILATION_SYNDROME("E66.2", "Morbid (Severe) Obesity with Alveolar Hypoventilation", true, false),

    /**
     * Major Depressive Disorder — psychiatric comorbidity requiring psychological clearance
     * in pre-op workup. Does not qualify for reduced BMI threshold on its own.
     * ICD-10-CM: F32
     */
    DEPRESSION("F32", "Depressive Episode", false, false),

    /**
     * Anxiety Disorder — psychiatric comorbidity requiring psychological clearance
     * in pre-op workup. Does not qualify for reduced BMI threshold on its own.
     * ICD-10-CM: F41
     */
    ANXIETY_DISORDER("F41", "Other Anxiety Disorders", false, false),

    // ===== ABSOLUTE CONTRAINDICATIONS (HARD-STOP) =====
    // These conditions trigger RULE_CONTRAIND_001..005 in HybridDecisionEngine.
    // None qualify for surgical candidacy.

    /**
     * Active malignancy — absolute contraindication per IFSO 2022.
     * Surgery may be reconsidered after oncologic treatment completion and
     * a minimum 5-year disease-free period for most neoplasias.
     * ICD-10-CM: Z85 (personal history of malignancy — used here as active)
     */
    ACTIVE_MALIGNANCY("Z85", "Neoplasia maligna activa", false, false),

    /**
     * Severe uncontrolled psychiatric disorder — absolute contraindication.
     * Requires psychiatric stabilization and specialist clearance before
     * bariatric candidacy can be reconsidered.
     * ICD-10-CM: F29
     */
    SEVERE_PSYCHIATRIC_DISORDER("F29", "Trastorno psiquiátrico severo no controlado", false, false),

    /**
     * Active substance abuse — absolute contraindication per IFSO 2022.
     * Minimum 12 months of abstinence and completed detoxification required.
     * ICD-10-CM: F10.2
     */
    ACTIVE_SUBSTANCE_ABUSE("F10.2", "Abuso activo de sustancias", false, false),

    /**
     * Decompensated liver cirrhosis (Child-Pugh C) — absolute contraindication.
     * Perioperative risk is unacceptably high; hepatic transplant evaluation required.
     * ICD-10-CM: K72.1
     */
    LIVER_CIRRHOSIS_DECOMPENSATED("K72.1", "Cirrosis hepática descompensada (Child-Pugh C)", false, false),

    /**
     * Severe uncontrolled cardiopulmonary disease — absolute contraindication.
     * Anaesthetic and perioperative risk outweighs potential benefit;
     * cardiological/pulmonary optimization required before reconsideration.
     * ICD-10-CM: J96
     */
    SEVERE_CARDIOPULMONARY_DISEASE("J96", "Enfermedad cardiopulmonar severa no controlada", false, false);

    private final String icd10Code;
    private final String clinicalName;

    /**
     * True if this comorbidity qualifies the patient for surgical candidacy
     * when BMI is in the 35-40 range (per IFSO 2022).
     */
    private final boolean qualifiesForBorderlineBmi;

    /**
     * True if this comorbidity enables exceptional metabolic surgery candidacy
     * when BMI is in the 30-35 range (per IFSO 2022 — only T2DM qualifies).
     */
    private final boolean qualifiesForExceptionalRange;

    Comorbidity(String icd10Code, String clinicalName,
                boolean qualifiesForBorderlineBmi, boolean qualifiesForExceptionalRange) {
        this.icd10Code = icd10Code;
        this.clinicalName = clinicalName;
        this.qualifiesForBorderlineBmi = qualifiesForBorderlineBmi;
        this.qualifiesForExceptionalRange = qualifiesForExceptionalRange;
    }

    /**
     * Returns the ICD-10-CM code for this comorbidity, used for FHIR mapping
     * and clinical record coding.
     *
     * @return the ICD-10-CM code string
     */
    public String getIcd10Code() {
        return icd10Code;
    }

    /**
     * Returns the full clinical name of this comorbidity.
     *
     * @return the clinical name as per ICD-10-CM classification
     */
    public String getClinicalName() {
        return clinicalName;
    }

    /**
     * Determines whether this comorbidity qualifies a patient for surgical candidacy
     * in the BMI 35-40 borderline range, per IFSO 2022 guidelines.
     *
     * @return true if this comorbidity qualifies for borderline BMI candidacy
     */
    public boolean isQualifyingForBorderlineBmi() {
        return qualifiesForBorderlineBmi;
    }

    /**
     * Determines whether this comorbidity qualifies a patient for exceptional
     * metabolic surgery candidacy in the BMI 30-35 range (only T2DM qualifies
     * under IFSO 2022).
     *
     * @return true if this comorbidity qualifies for exceptional range candidacy
     */
    public boolean isQualifyingForExceptionalRange() {
        return qualifiesForExceptionalRange;
    }
}
