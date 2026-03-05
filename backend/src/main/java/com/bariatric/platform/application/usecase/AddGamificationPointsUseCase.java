package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.GamificationResponse;
import com.bariatric.platform.domain.model.gamification.GamificationEvent;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.util.UUID;

/**
 * Inbound port for awarding gamification points to a bariatric patient.
 *
 * <p>This use case is invoked when a patient performs an engagement action
 * (check-in, photo submission, milestone completion, appointment attendance).
 * It:
 * <ol>
 *   <li>Validates the event is legitimate for this patient/tenant</li>
 *   <li>Determines points to award from {@link GamificationEvent#getPoints()}</li>
 *   <li>Checks for tier advancement</li>
 *   <li>Persists the event to the points_program table</li>
 *   <li>Returns the updated gamification profile</li>
 * </ol>
 *
 * <p>Points are cumulative and never reduced. Events are immutable once recorded.
 */
public interface AddGamificationPointsUseCase {

    /**
     * Awards points to a patient for a specific engagement event and returns
     * the updated gamification profile.
     *
     * @param patientId        the patient being awarded points
     * @param clinicalCenterId the tenant scope
     * @param event            the gamification event type that occurred
     * @param referenceId      optional UUID of the entity that triggered this event
     *                         (appointment UUID, photo UUID, milestone ID, etc.)
     * @param awardedBy        UUID of the user or system principal awarding the points
     * @return the updated gamification profile including new total, tier, and event
     */
    GamificationResponse awardPoints(PatientId patientId,
                                     TenantId clinicalCenterId,
                                     GamificationEvent event,
                                     UUID referenceId,
                                     UUID awardedBy);
}
