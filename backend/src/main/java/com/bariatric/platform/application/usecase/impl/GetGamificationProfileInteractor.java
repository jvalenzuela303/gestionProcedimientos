package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.GamificationResponse;
import com.bariatric.platform.application.usecase.GetGamificationProfileUseCase;
import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.model.gamification.PatientTier;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.PatientRepository;
import com.bariatric.platform.infrastructure.persistence.entity.PointsProgramEntity;
import com.bariatric.platform.infrastructure.persistence.repo.PointsProgramJpaRepository;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import io.micrometer.core.annotation.Timed;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;

/**
 * Use case interactor for retrieving a patient's gamification profile.
 *
 * <p>Reads the current gamification state from the points_program event ledger,
 * computing totals, streak, and badge list on the fly.
 *
 * <p>For high-traffic scenarios, consider caching the profile in Redis with a
 * key pattern {@code gamification:{tenantId}:{patientId}} and TTL of 5 minutes,
 * invalidated on each points award event.
 */
@Service
public class GetGamificationProfileInteractor implements GetGamificationProfileUseCase {

    private static final int RECENT_EVENTS_COUNT = 10;
    private static final int STREAK_WINDOW_DAYS = 30;

    private final PatientRepository patientRepository;
    private final PointsProgramJpaRepository pointsRepository;

    public GetGamificationProfileInteractor(PatientRepository patientRepository,
                                             PointsProgramJpaRepository pointsRepository) {
        this.patientRepository = patientRepository;
        this.pointsRepository = pointsRepository;
    }

    /**
     * {@inheritDoc}
     *
     * <p>Reads are transactional (read-only) to ensure a consistent snapshot
     * of the event ledger when computing totals and recent activity.
     */
    @Override
    @Transactional(readOnly = true)
    @Timed(value = "bariatric.usecase.gamification.profile",
           description = "Time to retrieve gamification profile")
    public GamificationResponse getProfile(PatientId patientId, TenantId clinicalCenterId) {
        // SECURITY: Tenant isolation check
        TenantId currentTenant = TenantContextHolder.requireCurrentTenant();
        if (!currentTenant.equals(clinicalCenterId)) {
            String userId = org.springframework.security.core.context.SecurityContextHolder
                    .getContext().getAuthentication() != null
                    ? org.springframework.security.core.context.SecurityContextHolder.getContext().getAuthentication().getName()
                    : "unknown";
            throw new com.bariatric.platform.domain.exception.TenantAccessViolationException(
                    userId,
                    currentTenant.value().toString(),
                    clinicalCenterId.value().toString());
        }

        // Verify patient exists
        patientRepository.findById(patientId, clinicalCenterId)
                .orElseThrow(() -> new EntityNotFoundException("Patient", patientId.toString()));

        // Get total points from event ledger
        int totalPoints = pointsRepository.sumPointsByPatientAndTenant(
                patientId.value(), clinicalCenterId.value());

        PatientTier tier = PatientTier.fromPoints(totalPoints);

        // Points to next tier
        int pointsToNext = computePointsToNextTier(totalPoints, tier);

        // Streak (check-ins in last 30 days)
        Instant since = Instant.now().minus(STREAK_WINDOW_DAYS, ChronoUnit.DAYS);
        long checkIns = pointsRepository.countCheckInsSince(
                patientId.value(), clinicalCenterId.value(), since);
        int streakDays = (int) Math.min(checkIns, STREAK_WINDOW_DAYS);

        // Recent events
        List<PointsProgramEntity> recent = pointsRepository.findRecentByPatientAndTenant(
                patientId.value(), clinicalCenterId.value(), PageRequest.of(0, RECENT_EVENTS_COUNT));

        List<GamificationResponse.RecentEventItem> recentEvents = recent.stream()
                .map(e -> new GamificationResponse.RecentEventItem(
                        e.getEventId(), e.getEventType().name(),
                        e.getPointsAwarded(), e.getTotalPointsAfter(), e.getAwardedAt()))
                .toList();

        // Most recent event timestamp
        Optional<PointsProgramEntity> latest = recent.isEmpty() ? Optional.empty() : Optional.of(recent.get(0));
        Instant lastEventAt = latest.map(PointsProgramEntity::getAwardedAt).orElse(null);

        // Badges
        List<String> badges = computeBadges(totalPoints, streakDays, recent);

        return new GamificationResponse(
                patientId.value(),
                clinicalCenterId.value(),
                totalPoints,
                tier.name(),
                tier.getDisplayName(),
                pointsToNext,
                streakDays,
                badges,
                recentEvents,
                false, // no tier advancement in read operation
                lastEventAt
        );
    }

    private int computePointsToNextTier(int totalPoints, PatientTier currentTier) {
        for (PatientTier t : PatientTier.values()) {
            if (t.getMinimumPoints() > totalPoints) {
                return t.getMinimumPoints() - totalPoints;
            }
        }
        return 0; // Already at max tier
    }

    private List<String> computeBadges(int totalPoints, int streakDays,
                                        List<PointsProgramEntity> recent) {
        List<String> badges = new ArrayList<>();
        if (totalPoints >= 10) badges.add("FIRST_POINTS");
        if (streakDays >= 7) badges.add("7_DAY_STREAK");
        if (streakDays >= 30) badges.add("30_DAY_STREAK");
        if (totalPoints >= PatientTier.COMPROMETIDO.getMinimumPoints()) badges.add("TIER_COMPROMETIDO");
        if (totalPoints >= PatientTier.DEDICADO.getMinimumPoints()) badges.add("TIER_DEDICADO");
        if (totalPoints >= PatientTier.CONSISTENTE.getMinimumPoints()) badges.add("TIER_CONSISTENTE");
        if (totalPoints >= PatientTier.EXPERTO.getMinimumPoints()) badges.add("TIER_EXPERTO");
        if (totalPoints >= PatientTier.CAMPEON.getMinimumPoints()) badges.add("TIER_CAMPEON");
        boolean hasMilestone = recent.stream().anyMatch(
                e -> e.getEventType() == PointsProgramEntity.GamificationEventJpa.MILESTONE_COMPLETION);
        if (hasMilestone) badges.add("MILESTONE_COMPLETER");
        return List.copyOf(badges);
    }
}
