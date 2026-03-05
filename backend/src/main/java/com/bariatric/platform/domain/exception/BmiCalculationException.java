package com.bariatric.platform.domain.exception;

/**
 * Thrown when BMI cannot be calculated due to invalid anthropometric input values.
 *
 * <p>Clinical context: this exception signals a data quality issue in the patient's
 * anthropometric record. It may indicate data entry error or a data migration problem.
 * The system must NOT silently discard invalid BMI inputs, as they directly affect
 * surgical candidacy evaluation.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.308(a)(8) - Data accuracy safeguards
 */
public class BmiCalculationException extends RuntimeException {

    /**
     * Creates a BmiCalculationException with a clinical description of the invalid input.
     *
     * @param message description of why the BMI calculation failed (safe to log — no PHI)
     */
    public BmiCalculationException(String message) {
        super(message);
    }

    /**
     * Creates a BmiCalculationException wrapping an underlying cause.
     *
     * @param message description of why the BMI calculation failed
     * @param cause   the underlying exception
     */
    public BmiCalculationException(String message, Throwable cause) {
        super(message, cause);
    }
}
