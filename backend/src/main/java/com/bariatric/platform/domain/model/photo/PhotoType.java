package com.bariatric.platform.domain.model.photo;

/**
 * Enumeration of standardized photo angles used in bariatric progress tracking.
 *
 * <p>The three standard views (FRONT, SIDE, BACK) are consistent with clinical
 * photography protocols used in bariatric surgery programs to objectively document
 * body composition changes across the surgical lifecycle.
 *
 * <p>All three angles are typically captured at each lifecycle stage to provide
 * a complete visual record for clinical review.
 */
public enum PhotoType {

    /**
     * Anterior (frontal) view — captures overall silhouette and abdominal profile.
     */
    FRONT,

    /**
     * Lateral (side) view — documents abdominal protrusion and posture changes.
     */
    SIDE,

    /**
     * Posterior (back) view — records dorsal body composition changes.
     */
    BACK
}
