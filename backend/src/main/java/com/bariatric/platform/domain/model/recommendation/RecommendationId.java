package com.bariatric.platform.domain.model.recommendation;

import java.util.UUID;

/**
 * Strongly-typed identity for an AI-generated clinical recommendation.
 *
 * <p>Wrapping the UUID prevents accidental cross-type identity assignment in methods
 * that handle multiple entity identities simultaneously. In an AI audit trail context,
 * this identity links the recommendation to a specific model inference event and
 * is used to retrieve the full AI decision record for regulatory review.
 *
 * // COMPLIANCE: HIPAA - RecommendationId is a synthetic identifier; contains no PHI.
 *                         Audit trail references this ID; the recommendation body is
 *                         stored separately with appropriate access controls.
 */
public record RecommendationId(UUID value) {

    /**
     * Canonical constructor — validates that the UUID is not null.
     */
    public RecommendationId {
        if (value == null) {
            throw new IllegalArgumentException("RecommendationId value must not be null");
        }
    }

    /**
     * Factory method to generate a new random RecommendationId for a new AI inference event.
     *
     * @return a new RecommendationId backed by a random UUID
     */
    public static RecommendationId generate() {
        return new RecommendationId(UUID.randomUUID());
    }

    /**
     * Reconstruct a RecommendationId from a persisted UUID string.
     *
     * @param value the UUID string representation
     * @return a RecommendationId instance
     */
    public static RecommendationId of(String value) {
        return new RecommendationId(UUID.fromString(value));
    }

    /**
     * Reconstruct a RecommendationId from a persisted UUID.
     *
     * @param value the UUID
     * @return a RecommendationId instance
     */
    public static RecommendationId of(UUID value) {
        return new RecommendationId(value);
    }

    @Override
    public String toString() {
        return value.toString();
    }
}
