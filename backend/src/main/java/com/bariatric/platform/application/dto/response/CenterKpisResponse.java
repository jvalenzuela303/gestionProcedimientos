package com.bariatric.platform.application.dto.response;

import java.time.LocalDate;
import java.util.UUID;

/**
 * Response DTO for clinical center Key Performance Indicators.
 *
 * <p>Provides the operational analytics summary for a clinical center (tenant),
 * including patient conversion funnel metrics, dropout rates, and clinical
 * compliance indicators. Used by center directors and clinical coordinators
 * for program management decisions.
 *
 * <p>Metrics are computed over the specified date range from the analytics views.
 * All rates are expressed as percentages [0.0, 100.0].
 *
 * // COMPLIANCE: HIPAA — KPI aggregates are de-identified statistical summaries.
 *                No individual patient data is exposed. Minimum group size of 5
 *                patients is enforced to prevent re-identification via small cell sizes.
 */
public record CenterKpisResponse(

        /** The clinical center (tenant) UUID these KPIs belong to. */
        UUID clinicalCenterId,

        /** The start of the reporting period. */
        LocalDate periodFrom,

        /** The end of the reporting period. */
        LocalDate periodTo,

        // ── Patient Volume ──────────────────────────────────────────────────

        /** Total registered patients in the period. */
        int totalPatients,

        /** Patients currently in active clinical evaluation. */
        int inEvaluationCount,

        /** Patients who completed pre-operative workup and are eligible for surgery. */
        int eligibleCount,

        // ── Conversion Funnel ───────────────────────────────────────────────

        /**
         * Rate of eligible patients who successfully undergo surgery.
         * Formula: (surgeries completed / eligible patients) × 100
         */
        double surgeryConversionRate,

        /**
         * Average number of days from initial registration to surgery date
         * for patients who completed the pathway.
         * Clinical benchmark: 90-180 days (program-dependent).
         */
        double avgDaysFromRegistrationToSurgery,

        // ── Retention & Dropout ─────────────────────────────────────────────

        /**
         * Percentage of registered patients who dropped out of the program
         * (defined as: no clinical contact for >90 days after enrollment).
         * Formula: (dropout count / total patients) × 100
         */
        double dropoutRate,

        /**
         * Percentage of patients classified as HIGH or CRITICAL dropout risk
         * by the deterministic scoring model.
         */
        double highRiskDropoutRate,

        // ── Post-Operative Compliance ───────────────────────────────────────

        /**
         * Percentage of post-operative patients who attended their 3-month follow-up.
         * This milestone has the strongest correlation with 1-year weight loss outcomes.
         */
        double postop3MonthComplianceRate,

        /**
         * Percentage of post-operative patients who attended their 12-month follow-up.
         * Key indicator for long-term program effectiveness.
         */
        double postop12MonthComplianceRate,

        // ── AI Program ──────────────────────────────────────────────────────

        /** Total AI recommendations generated in the period. */
        int totalAiRecommendationsGenerated,

        /** AI recommendations that have been reviewed by a physician. */
        int aiRecommendationsReviewed,

        /**
         * Percentage of AI recommendations reviewed within 24 hours.
         * Clinical governance target: >80% within 24 hours.
         */
        double aiReviewWithin24hRate,

        // ── Gamification ────────────────────────────────────────────────────

        /**
         * Average gamification points per active patient in the period.
         * Proxy for overall program engagement intensity.
         */
        double avgPointsPerActivePatient,

        /**
         * Percentage of active patients with a streak of 7+ consecutive days.
         * Indicates sustained daily engagement with the program.
         */
        double sevenDayStreakRate
) {}
