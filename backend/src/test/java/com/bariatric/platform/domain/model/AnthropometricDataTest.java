package com.bariatric.platform.domain.model;

import com.bariatric.platform.domain.exception.BmiCalculationException;
import com.bariatric.platform.domain.model.shared.AnthropometricData;
import org.junit.jupiter.api.DisplayName;
import org.junit.jupiter.api.Nested;
import org.junit.jupiter.api.Test;

import java.math.BigDecimal;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

/**
 * Unit tests for AnthropometricData BMI calculation and surgical candidacy thresholds.
 *
 * <p>Tests validate:
 * <ul>
 *   <li>BMI formula accuracy to 2 decimal places</li>
 *   <li>Input validation boundaries</li>
 *   <li>IFSO 2022 threshold classification methods</li>
 * </ul>
 */
@DisplayName("AnthropometricData — BMI Calculation and Threshold Classification")
class AnthropometricDataTest {

    // =========================================================================
    // BMI CALCULATION ACCURACY
    // =========================================================================

    @Nested
    @DisplayName("BMI Calculation")
    class BmiCalculationTests {

        @Test
        @DisplayName("Standard case: 100 kg / 1.70 m = BMI 34.60")
        void standardBmiCalculation() {
            AnthropometricData data = new AnthropometricData(
                    new BigDecimal("100"), new BigDecimal("170"));

            BigDecimal bmi = data.bmi();

            assertThat(bmi).isEqualByComparingTo(new BigDecimal("34.60"));
        }

        @Test
        @DisplayName("Absolute candidacy: 120 kg / 1.65 m = BMI 44.08")
        void absoluteCandidacyBmi() {
            AnthropometricData data = new AnthropometricData(
                    new BigDecimal("120"), new BigDecimal("165"));

            BigDecimal bmi = data.bmi();

            assertThat(bmi).isEqualByComparingTo(new BigDecimal("44.08"));
        }

        @Test
        @DisplayName("Below threshold: 70 kg / 1.65 m = BMI 25.71")
        void belowThresholdBmi() {
            AnthropometricData data = new AnthropometricData(
                    new BigDecimal("70"), new BigDecimal("165"));

            BigDecimal bmi = data.bmi();

            assertThat(bmi).isEqualByComparingTo(new BigDecimal("25.71"));
        }

        @Test
        @DisplayName("BMI calculation rounds to 2 decimal places")
        void bmiRoundsTo2Decimals() {
            AnthropometricData data = new AnthropometricData(
                    new BigDecimal("100"), new BigDecimal("163"));

            BigDecimal bmi = data.bmi();

            // 100 / (1.63)^2 = 100 / 2.6569 = 37.64...
            assertThat(bmi.scale()).isEqualTo(2);
        }

        @Test
        @DisplayName("BMI exactly at 30.00 threshold")
        void bmiExactlyAt30() {
            // 80.64 kg / 1.64 m = BMI ~30.0
            AnthropometricData data = new AnthropometricData(
                    new BigDecimal("80.7"), new BigDecimal("164"));

            BigDecimal bmi = data.bmi();

            assertThat(bmi.compareTo(new BigDecimal("29.5"))).isGreaterThan(0);
            assertThat(bmi.compareTo(new BigDecimal("30.5"))).isLessThan(0);
        }
    }

    // =========================================================================
    // SURGICAL CANDIDACY THRESHOLD METHODS
    // =========================================================================

    @Nested
    @DisplayName("Surgical Candidacy Threshold Classification")
    class ThresholdClassificationTests {

        @Test
        @DisplayName("BMI 40 should be absolute surgical candidacy")
        void bmi40_isAbsoluteSurgicalCandidacy() {
            AnthropometricData data = new AnthropometricData(
                    new BigDecimal("100"), new BigDecimal("158.1")); // ~BMI 40

            assertThat(data.isAbsoluteSurgicalCandidacy()).isTrue();
            assertThat(data.requiresComorbidityEvaluation()).isFalse();
            assertThat(data.isBelowSurgicalThreshold()).isFalse();
        }

        @Test
        @DisplayName("BMI 38 should require comorbidity evaluation")
        void bmi38_requiresComorbidityEvaluation() {
            AnthropometricData data = new AnthropometricData(
                    new BigDecimal("102"), new BigDecimal("164")); // ~BMI 37.9

            assertThat(data.isAbsoluteSurgicalCandidacy()).isFalse();
            assertThat(data.requiresComorbidityEvaluation()).isTrue();
            assertThat(data.isBelowSurgicalThreshold()).isFalse();
        }

        @Test
        @DisplayName("BMI 29 should be below surgical threshold")
        void bmi29_isBelowThreshold() {
            AnthropometricData data = new AnthropometricData(
                    new BigDecimal("78"), new BigDecimal("164")); // ~BMI 29.0

            assertThat(data.isBelowSurgicalThreshold()).isTrue();
            assertThat(data.isAbsoluteSurgicalCandidacy()).isFalse();
            assertThat(data.requiresComorbidityEvaluation()).isFalse();
        }

        @Test
        @DisplayName("BMI 32 should be in exceptional range (30-35)")
        void bmi32_isInExceptionalRange() {
            AnthropometricData data = new AnthropometricData(
                    new BigDecimal("86"), new BigDecimal("164")); // ~BMI 31.97

            assertThat(data.isInExceptionalRange()).isTrue();
            assertThat(data.requiresQualifyingComorbidity()).isFalse();
        }

        @Test
        @DisplayName("BMI 37 should require qualifying comorbidity (35-40 range)")
        void bmi37_requiresQualifyingComorbidity() {
            AnthropometricData data = new AnthropometricData(
                    new BigDecimal("99"), new BigDecimal("163")); // ~BMI 37.25

            assertThat(data.requiresQualifyingComorbidity()).isTrue();
            assertThat(data.isInExceptionalRange()).isFalse();
        }
    }

    // =========================================================================
    // INPUT VALIDATION
    // =========================================================================

    @Nested
    @DisplayName("Input Validation")
    class InputValidationTests {

        @Test
        @DisplayName("Null weight should throw BmiCalculationException")
        void nullWeight_throwsBmiCalculationException() {
            assertThatThrownBy(() ->
                    new AnthropometricData(null, new BigDecimal("170")))
                    .isInstanceOf(BmiCalculationException.class)
                    .hasMessageContaining("Weight must be between");
        }

        @Test
        @DisplayName("Null height should throw BmiCalculationException")
        void nullHeight_throwsBmiCalculationException() {
            assertThatThrownBy(() ->
                    new AnthropometricData(new BigDecimal("80"), null))
                    .isInstanceOf(BmiCalculationException.class)
                    .hasMessageContaining("Height must be between");
        }

        @Test
        @DisplayName("Weight below 20 kg should throw BmiCalculationException")
        void weightBelow20_throwsBmiCalculationException() {
            assertThatThrownBy(() ->
                    new AnthropometricData(new BigDecimal("15"), new BigDecimal("160")))
                    .isInstanceOf(BmiCalculationException.class);
        }

        @Test
        @DisplayName("Weight above 700 kg should throw BmiCalculationException")
        void weightAbove700_throwsBmiCalculationException() {
            assertThatThrownBy(() ->
                    new AnthropometricData(new BigDecimal("750"), new BigDecimal("160")))
                    .isInstanceOf(BmiCalculationException.class);
        }

        @Test
        @DisplayName("Height below 100 cm should throw BmiCalculationException")
        void heightBelow100_throwsBmiCalculationException() {
            assertThatThrownBy(() ->
                    new AnthropometricData(new BigDecimal("80"), new BigDecimal("90")))
                    .isInstanceOf(BmiCalculationException.class);
        }

        @Test
        @DisplayName("Height above 250 cm should throw BmiCalculationException")
        void heightAbove250_throwsBmiCalculationException() {
            assertThatThrownBy(() ->
                    new AnthropometricData(new BigDecimal("80"), new BigDecimal("280")))
                    .isInstanceOf(BmiCalculationException.class);
        }

        @Test
        @DisplayName("Valid minimum weight (20 kg) should not throw")
        void validMinimumWeight_shouldNotThrow() {
            AnthropometricData data = new AnthropometricData(
                    new BigDecimal("20"), new BigDecimal("150"));
            assertThat(data.bmi()).isNotNull();
        }

        @Test
        @DisplayName("Valid minimum height (100 cm) should not throw")
        void validMinimumHeight_shouldNotThrow() {
            AnthropometricData data = new AnthropometricData(
                    new BigDecimal("50"), new BigDecimal("100"));
            assertThat(data.bmi()).isNotNull();
        }
    }
}
