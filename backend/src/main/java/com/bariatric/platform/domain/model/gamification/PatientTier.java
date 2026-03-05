package com.bariatric.platform.domain.model.gamification;

import java.util.Arrays;
import java.util.Comparator;

/**
 * Patient engagement tier in the bariatric gamification program.
 *
 * <p>Tiers reflect cumulative adherence commitment. The tier system provides
 * patients with visible milestones that correlate with clinical outcome improvements.
 * Clinical staff use the tier as a quick proxy for patient engagement risk stratification:
 * patients below COMPROMETIDO (100 pts) within the first 90 days post-op warrant
 * proactive dropout prevention outreach.
 *
 * <p>Tier thresholds were calibrated against the bariatric program's historical
 * cohort data to represent meaningful behavioral clusters, not arbitrary gamification
 * levels. Each threshold corresponds to approximately:
 * <ul>
 *   <li>PRINCIPIANTE: First weeks, minimal engagement</li>
 *   <li>COMPROMETIDO: ~2 months consistent check-ins</li>
 *   <li>DEDICADO: ~5 months with appointments attended</li>
 *   <li>CONSISTENTE: ~10 months adherent</li>
 *   <li>EXPERTO: Full first post-op year completed</li>
 *   <li>CAMPEON: Multi-year sustained engagement</li>
 * </ul>
 */
public enum PatientTier {

    /** New patients; minimal engagement history. Minimum threshold: 0 points. */
    PRINCIPIANTE(0, "Principiante", "Inicio del camino bariátrico"),

    /** Emerging commitment; regular check-ins established. Threshold: 100 points. */
    COMPROMETIDO(100, "Comprometido", "Adherencia inicial demostrada"),

    /** Sustained engagement with clinical appointments. Threshold: 250 points. */
    DEDICADO(250, "Dedicado", "Compromiso sostenido con el programa"),

    /** Consistent multi-month adherence pattern. Threshold: 500 points. */
    CONSISTENTE(500, "Consistente", "Patrón de adherencia sólido establecido"),

    /** First-year post-op milestone completion. Threshold: 1000 points. */
    EXPERTO(1000, "Experto", "Primer año postoperatorio completado con éxito"),

    /** Multi-year exemplary engagement; serves as peer motivation model. Threshold: 2500 points. */
    CAMPEON(2500, "Campeón", "Referente de excelencia en adherencia bariátrica");

    private final int minimumPoints;
    private final String displayName;
    private final String clinicalDescription;

    PatientTier(int minimumPoints, String displayName, String clinicalDescription) {
        this.minimumPoints = minimumPoints;
        this.displayName = displayName;
        this.clinicalDescription = clinicalDescription;
    }

    /**
     * Returns the minimum cumulative point threshold required to reach this tier.
     *
     * @return minimum points, always non-negative
     */
    public int getMinimumPoints() {
        return minimumPoints;
    }

    /**
     * Returns the Spanish display name shown to patients in the mobile app.
     *
     * @return localized display name
     */
    public String getDisplayName() {
        return displayName;
    }

    /**
     * Returns the clinical staff description of what this tier indicates
     * about patient engagement behavior.
     *
     * @return clinical description for staff-facing interfaces
     */
    public String getClinicalDescription() {
        return clinicalDescription;
    }

    /**
     * Determines the highest tier a patient qualifies for given their accumulated points.
     *
     * <p>Iterates all tiers in descending threshold order and returns the first one
     * whose minimum point threshold the patient meets or exceeds.
     *
     * @param totalPoints cumulative gamification points (must be non-negative)
     * @return the appropriate PatientTier for this point total
     * @throws IllegalArgumentException if totalPoints is negative
     */
    public static PatientTier fromPoints(int totalPoints) {
        if (totalPoints < 0) {
            throw new IllegalArgumentException(
                    "Total gamification points cannot be negative, received: " + totalPoints);
        }
        return Arrays.stream(values())
                .sorted(Comparator.comparingInt(PatientTier::getMinimumPoints).reversed())
                .filter(tier -> totalPoints >= tier.minimumPoints)
                .findFirst()
                .orElse(PRINCIPIANTE);
    }

    /**
     * Determines whether a patient has advanced to a new tier given their old and new point totals.
     * Used to trigger tier-advancement notifications in the mobile app.
     *
     * @param previousPoints the patient's point total before the current event
     * @param newPoints      the patient's point total after the current event
     * @return true if the patient moved to a higher tier
     */
    public static boolean hasTierAdvanced(int previousPoints, int newPoints) {
        return fromPoints(newPoints) != fromPoints(previousPoints);
    }
}
