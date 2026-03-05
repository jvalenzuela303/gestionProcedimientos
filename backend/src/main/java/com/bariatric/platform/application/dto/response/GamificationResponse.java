package com.bariatric.platform.application.dto.response;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

/**
 * Response DTO for gamification program status and recent activity for a patient.
 *
 * <p>Provides the current engagement state in the bariatric gamification program:
 * accumulated points, tier status, active streak, earned badges, and the recent
 * event history used to display the activity feed in the mobile app.
 *
 * <p>This response is designed to be returned by the patient-facing mobile app
 * AND the clinical staff dashboard. It contains only behavioral/gamification data —
 * no clinical PHI.
 *
 * // COMPLIANCE: HIPAA — No PHI in this response. Patient identified by synthetic UUID only.
 *                Safe to cache at the API gateway layer for mobile performance.
 */
public record GamificationResponse(

        /** The patient's synthetic UUID identifier. */
        UUID patientId,

        /** The clinical center context. */
        UUID clinicalCenterId,

        /**
         * Total accumulated gamification points since program enrollment.
         * This is the cumulative sum of all awarded events.
         */
        int totalPoints,

        /**
         * Current engagement tier based on total points.
         * One of: PRINCIPIANTE, COMPROMETIDO, DEDICADO, CONSISTENTE, EXPERTO, CAMPEON
         */
        String tier,

        /** The Spanish display name of the current tier (for UI rendering). */
        String tierDisplayName,

        /**
         * Points needed to reach the next tier, or 0 if at maximum tier (CAMPEON).
         */
        int pointsToNextTier,

        /**
         * Number of consecutive days with at least one check-in event.
         * Used for streak badge and daily engagement incentives.
         */
        int streakDays,

        /**
         * List of earned badge identifiers.
         * Badges are permanent achievements; once earned, never revoked.
         * Example values: "FIRST_CHECK_IN", "30_DAY_STREAK", "MILESTONE_3_MONTHS"
         */
        List<String> badges,

        /**
         * The last 10 gamification events for the activity feed.
         * Ordered newest first.
         */
        List<RecentEventItem> recentEvents,

        /** Whether the patient advanced to a new tier with their most recent event. */
        boolean justAdvancedTier,

        /** Timestamp of the most recent gamification event (null if no events yet). */
        Instant lastEventAt

) {

    /**
     * A single entry in the recent events activity feed.
     *
     * @param eventId      the unique event UUID
     * @param eventType    the gamification event type (CHECK_IN, PHOTO_SUBMISSION, etc.)
     * @param pointsAwarded points awarded for this event
     * @param totalAfter   cumulative points after this event
     * @param awardedAt    when the event was awarded
     */
    public record RecentEventItem(
            UUID eventId,
            String eventType,
            int pointsAwarded,
            int totalAfter,
            Instant awardedAt
    ) {}
}
