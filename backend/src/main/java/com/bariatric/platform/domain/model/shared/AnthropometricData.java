package com.bariatric.platform.domain.model.shared;

import com.bariatric.platform.domain.exception.BmiCalculationException;

import java.math.BigDecimal;
import java.math.RoundingMode;

/**
 * Anthropometric measurements used to evaluate bariatric surgical candidacy.
 *
 * <p>BMI (Body Mass Index) is the primary clinical threshold defined by IFSO (International
 * Federation for the Surgery of Obesity) 2022 guidelines:
 * <ul>
 *   <li>BMI >= 40: absolute surgical candidacy regardless of comorbidities</li>
 *   <li>BMI 35-40: candidacy requires at least one qualifying comorbidity</li>
 *   <li>BMI 30-35: exceptional candidacy only with Type 2 Diabetes Mellitus</li>
 *   <li>BMI < 30: not eligible under current IFSO guidelines</li>
 * </ul>
 *
 * // COMPLIANCE: GDPR Art. 9 — weight and height constitute health data (special category)
 * //   and must be handled with explicit consent and purpose limitation.
 */
public record AnthropometricData(
        BigDecimal weightKg,
        BigDecimal heightCm
) {

    /** Minimum clinically valid weight in kg (prevents data entry errors). */
    private static final BigDecimal MIN_WEIGHT_KG = new BigDecimal("20.0");

    /** Maximum clinically valid weight in kg. */
    private static final BigDecimal MAX_WEIGHT_KG = new BigDecimal("700.0");

    /** Minimum clinically valid height in cm. */
    private static final BigDecimal MIN_HEIGHT_CM = new BigDecimal("100.0");

    /** Maximum clinically valid height in cm. */
    private static final BigDecimal MAX_HEIGHT_CM = new BigDecimal("250.0");

    /** IFSO threshold for absolute surgical candidacy without comorbidities. */
    private static final BigDecimal BMI_ABSOLUTE_THRESHOLD = new BigDecimal("40.0");

    /** IFSO threshold requiring comorbidity for surgical candidacy. */
    private static final BigDecimal BMI_COMORBIDITY_THRESHOLD = new BigDecimal("35.0");

    /** IFSO exceptional threshold for T2DM with metabolic surgery indication. */
    private static final BigDecimal BMI_EXCEPTIONAL_THRESHOLD = new BigDecimal("30.0");

    /**
     * Canonical constructor — validates all anthropometric input ranges.
     *
     * @throws BmiCalculationException if weight or height are outside clinical validity ranges
     */
    public AnthropometricData {
        if (weightKg == null || weightKg.compareTo(MIN_WEIGHT_KG) < 0 || weightKg.compareTo(MAX_WEIGHT_KG) > 0) {
            throw new BmiCalculationException(
                    String.format("Weight must be between %s and %s kg; received: %s",
                            MIN_WEIGHT_KG, MAX_WEIGHT_KG, weightKg));
        }
        if (heightCm == null || heightCm.compareTo(MIN_HEIGHT_CM) < 0 || heightCm.compareTo(MAX_HEIGHT_CM) > 0) {
            throw new BmiCalculationException(
                    String.format("Height must be between %s and %s cm; received: %s",
                            MIN_HEIGHT_CM, MAX_HEIGHT_CM, heightCm));
        }
    }

    /**
     * Calculates Body Mass Index using the formula BMI = weight(kg) / height(m)^2.
     *
     * <p>Height is converted from centimeters to meters before calculation.
     * Result is rounded to 2 decimal places using HALF_UP, matching clinical conventions.
     *
     * @return BMI value rounded to 2 decimal places
     */
    public BigDecimal bmi() {
        BigDecimal heightMeters = heightCm.divide(new BigDecimal("100"), 6, RoundingMode.HALF_UP);
        BigDecimal heightSquared = heightMeters.multiply(heightMeters);
        return weightKg.divide(heightSquared, 2, RoundingMode.HALF_UP);
    }

    /**
     * Determines if the patient meets IFSO criteria for absolute surgical candidacy
     * (BMI >= 40), which does not require additional comorbidities to proceed.
     *
     * @return true if BMI is at or above the absolute threshold
     */
    public boolean isAbsoluteSurgicalCandidacy() {
        return bmi().compareTo(BMI_ABSOLUTE_THRESHOLD) >= 0;
    }

    /**
     * Determines if the patient falls in the BMI range (30-40) that requires
     * comorbidity evaluation before surgical candidacy can be established.
     *
     * @return true if BMI is between 30 (inclusive) and 40 (exclusive)
     */
    public boolean requiresComorbidityEvaluation() {
        BigDecimal bmi = bmi();
        return bmi.compareTo(BMI_EXCEPTIONAL_THRESHOLD) >= 0
                && bmi.compareTo(BMI_ABSOLUTE_THRESHOLD) < 0;
    }

    /**
     * Determines if the patient's BMI is below the lowest IFSO surgical threshold (30),
     * making them ineligible for bariatric surgery under current guidelines.
     *
     * @return true if BMI is below 30
     */
    public boolean isBelowSurgicalThreshold() {
        return bmi().compareTo(BMI_EXCEPTIONAL_THRESHOLD) < 0;
    }

    /**
     * Determines if the patient is in the BMI range 35-40 that requires
     * at least one qualifying comorbidity (not just T2DM) for candidacy.
     *
     * @return true if BMI is between 35 (inclusive) and 40 (exclusive)
     */
    public boolean requiresQualifyingComorbidity() {
        BigDecimal bmi = bmi();
        return bmi.compareTo(BMI_COMORBIDITY_THRESHOLD) >= 0
                && bmi.compareTo(BMI_ABSOLUTE_THRESHOLD) < 0;
    }

    /**
     * Determines if the patient is in the exceptional BMI range 30-35
     * where only T2DM (metabolic surgery indication) qualifies.
     *
     * @return true if BMI is between 30 (inclusive) and 35 (exclusive)
     */
    public boolean isInExceptionalRange() {
        BigDecimal bmi = bmi();
        return bmi.compareTo(BMI_EXCEPTIONAL_THRESHOLD) >= 0
                && bmi.compareTo(BMI_COMORBIDITY_THRESHOLD) < 0;
    }
}
