package com.bariatric.platform.domain.model.gamification;

/**
 * Enumeration of patient engagement events that award points in the bariatric
 * gamification program.
 *
 * <p>Clinical Rationale: Gamification is used as a behavioral intervention strategy
 * to improve long-term adherence to the bariatric follow-up protocol. Research in
 * metabolic surgery outcomes shows that sustained engagement with post-operative
 * monitoring correlates with better weight loss outcomes and reduced complication rates.
 *
 * <p>Point values are calibrated to incentivize the highest-impact behaviors:
 * <ul>
 *   <li>MILESTONE_COMPLETION (100 pts) — attending key clinical checkpoints (1m, 3m, 6m, 12m)
 *       has the strongest evidence base for outcome improvement.</li>
 *   <li>PHOTO_SUBMISSION (25 pts) — visual body composition tracking supports clinical
 *       assessment and patient motivation simultaneously.</li>
 *   <li>APPOINTMENT_ATTENDED (50 pts) — in-person visits are weighted higher than
 *       app check-ins due to their direct clinical value.</li>
 *   <li>CHECK_IN (10 pts) — daily app engagement is the foundation of continuous monitoring.</li>
 * </ul>
 */
public enum GamificationEvent {

    /**
     * Patient completed a daily or weekly digital check-in via the app.
     * Captures: weight, mood, physical activity, dietary adherence.
     * Awards 10 points.
     */
    CHECK_IN(10),

    /**
     * Patient submitted an evolution photo for visual progress tracking.
     * Photos are stored encrypted and reviewed by clinical staff.
     * Awards 25 points.
     */
    PHOTO_SUBMISSION(25),

    /**
     * Patient successfully completed a clinical milestone checkpoint:
     * 1-month, 3-month, 6-month, or 12-month post-operative evaluation.
     * This is the highest-impact engagement behavior for outcome prediction.
     * Awards 100 points.
     */
    MILESTONE_COMPLETION(100),

    /**
     * Patient attended a scheduled clinical appointment (nutritionist,
     * psychologist, or bariatric surgeon follow-up).
     * Awards 50 points.
     */
    APPOINTMENT_ATTENDED(50);

    private final int points;

    GamificationEvent(int points) {
        this.points = points;
    }

    /**
     * Returns the number of points awarded for this engagement event.
     *
     * @return point value, always positive
     */
    public int getPoints() {
        return points;
    }
}
