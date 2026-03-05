package com.bariatric.platform.domain.model.patient;

import java.util.List;

/**
 * Sealed interface representing the bariatric surgical candidacy status of a patient,
 * evaluated according to IFSO 2022 clinical guidelines.
 *
 * <p>Using a sealed interface with pattern-matched records enables exhaustive handling
 * of all possible candidacy outcomes at compile time, preventing unchecked case omissions
 * in clinical workflow code. This is a critical safety feature in a medical platform.
 *
 * <p>The three possible states are:
 * <ul>
 *   <li>{@link Eligible} — patient meets all criteria; cleared for surgical scheduling</li>
 *   <li>{@link Pending} — patient may qualify but requires additional workup or evaluation</li>
 *   <li>{@link NotEligible} — patient does not meet IFSO criteria at this time</li>
 * </ul>
 */
public sealed interface CandidacyStatus
        permits CandidacyStatus.Eligible, CandidacyStatus.Pending, CandidacyStatus.NotEligible {

    /**
     * Patient has completed all required pre-operative evaluations and meets
     * IFSO criteria for bariatric surgery. Surgery can be scheduled.
     *
     * @param reason clinical rationale for eligibility determination
     */
    record Eligible(String reason) implements CandidacyStatus {
        public Eligible {
            if (reason == null || reason.isBlank()) {
                throw new IllegalArgumentException("Eligibility reason must not be blank");
            }
        }
    }

    /**
     * Patient may qualify for surgery but has outstanding pre-operative requirements.
     * Surgery cannot be scheduled until all pending items are resolved.
     *
     * @param pendingItems list of required studies, clearances, or evaluations that must be completed
     */
    record Pending(List<String> pendingItems) implements CandidacyStatus {
        public Pending {
            if (pendingItems == null || pendingItems.isEmpty()) {
                throw new IllegalArgumentException("Pending candidacy must have at least one pending item");
            }
            pendingItems = List.copyOf(pendingItems); // COMPLIANCE: GDPR - immutable to prevent tampering
        }
    }

    /**
     * Patient does not meet current IFSO 2022 eligibility criteria for bariatric surgery.
     * May be re-evaluated after lifestyle intervention, weight loss, or guideline updates.
     *
     * @param reason clinical rationale for ineligibility determination
     */
    record NotEligible(String reason) implements CandidacyStatus {
        public NotEligible {
            if (reason == null || reason.isBlank()) {
                throw new IllegalArgumentException("Ineligibility reason must not be blank");
            }
        }
    }
}
