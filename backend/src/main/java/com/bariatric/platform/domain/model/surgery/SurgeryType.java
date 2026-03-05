package com.bariatric.platform.domain.model.surgery;

/**
 * Enumeration of bariatric surgical procedure types performed in this platform.
 *
 * <p>Each procedure type has different candidacy requirements, expected outcomes,
 * and post-operative follow-up protocols. The AI recommendation engine considers
 * surgery type when generating clinical suggestions.
 *
 * <p>Classification based on IFSO and ASMBS procedure categorizations.
 */
public enum SurgeryType {

    /**
     * Sleeve Gastrectomy — restrictive procedure removing approximately 75-80% of the stomach.
     * Most commonly performed bariatric procedure globally.
     * Typical operating time: 60-90 minutes.
     */
    SLEEVE("Sleeve Gastrectomy", "SG", 90),

    /**
     * Roux-en-Y Gastric Bypass — combined restrictive and malabsorptive procedure.
     * Gold standard for T2DM resolution; more complex than sleeve.
     * Typical operating time: 90-150 minutes.
     */
    BYPASS("Roux-en-Y Gastric Bypass", "RYGB", 150),

    /**
     * Adjustable Gastric Band — purely restrictive, reversible procedure.
     * Less commonly performed due to inferior long-term outcomes compared to sleeve/bypass.
     * Typical operating time: 45-60 minutes.
     */
    BAND("Adjustable Gastric Band", "AGB", 60),

    /**
     * Revision Surgery — conversion or revision of a prior bariatric procedure.
     * Highest complexity; requires specialized surgeon certification.
     * Typical operating time: 120-240 minutes.
     */
    REVISION("Revision/Conversion Bariatric Surgery", "REV", 240),

    /**
     * Mini Gastric Bypass (One Anastomosis Gastric Bypass) — simpler version of RYGB
     * with comparable outcomes. Growing in adoption per IFSO 2023 position statement.
     * Typical operating time: 60-90 minutes.
     */
    MINI_BYPASS("Mini Gastric Bypass (OAGB)", "OAGB", 90);

    private final String clinicalName;
    private final String abbreviation;

    /** Estimated typical operating time in minutes, used for OR scheduling. */
    private final int estimatedMinutes;

    SurgeryType(String clinicalName, String abbreviation, int estimatedMinutes) {
        this.clinicalName = clinicalName;
        this.abbreviation = abbreviation;
        this.estimatedMinutes = estimatedMinutes;
    }

    /**
     * Returns the full clinical name of the procedure as used in clinical documentation.
     *
     * @return the clinical procedure name
     */
    public String getClinicalName() {
        return clinicalName;
    }

    /**
     * Returns the standard abbreviation for use in reports and compact displays.
     *
     * @return the procedure abbreviation
     */
    public String getAbbreviation() {
        return abbreviation;
    }

    /**
     * Returns the estimated typical operating time in minutes.
     * Used by the OR scheduling system for slot allocation.
     *
     * @return estimated minutes in the operating room
     */
    public int getEstimatedMinutes() {
        return estimatedMinutes;
    }

    /**
     * Determines whether this surgery type requires specialized revision surgeon certification.
     *
     * @return true if revision surgeon qualification is required
     */
    public boolean requiresRevisionCertification() {
        return this == REVISION;
    }
}
