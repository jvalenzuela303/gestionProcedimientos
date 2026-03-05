package com.bariatric.platform.domain.exception;

/**
 * Thrown when an attempt is made to advance a patient's lifecycle stage
 * through an invalid transition (e.g., skipping from REGISTRATION directly to
 * SURGERY_SCHEDULED without completing candidacy evaluation).
 *
 * <p>Clinical context: bariatric care follows a strict clinical pathway that cannot
 * be shortcut without compromising patient safety and regulatory compliance.
 * Attempting an invalid lifecycle transition is a data integrity error.
 */
public class InvalidLifecycleTransitionException extends RuntimeException {

    private final String entityType;
    private final String entityId;
    private final String fromStage;
    private final String toStage;

    /**
     * Creates an InvalidLifecycleTransitionException describing the invalid transition.
     *
     * @param entityType the type of entity (e.g., "Patient")
     * @param entityId   the synthetic entity identifier
     * @param fromStage  the current stage
     * @param toStage    the attempted target stage
     */
    public InvalidLifecycleTransitionException(String entityType, String entityId,
                                                String fromStage, String toStage) {
        super(String.format(
                "Invalid lifecycle transition for %s[%s]: %s -> %s is not permitted",
                entityType, entityId, fromStage, toStage));
        this.entityType = entityType;
        this.entityId = entityId;
        this.fromStage = fromStage;
        this.toStage = toStage;
    }

    public String getEntityType() {
        return entityType;
    }

    public String getEntityId() {
        return entityId;
    }

    public String getFromStage() {
        return fromStage;
    }

    public String getToStage() {
        return toStage;
    }
}
