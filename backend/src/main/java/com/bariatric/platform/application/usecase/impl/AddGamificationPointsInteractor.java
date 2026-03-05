package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.GamificationResponse;
import com.bariatric.platform.application.usecase.AddGamificationPointsUseCase;
import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.model.gamification.GamificationEvent;
import com.bariatric.platform.domain.model.gamification.PatientTier;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.AuditLogPort;
import com.bariatric.platform.domain.port.out.PatientRepository;
import com.bariatric.platform.infrastructure.persistence.entity.PointsProgramEntity;
import com.bariatric.platform.infrastructure.persistence.repo.PointsProgramJpaRepository;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import io.micrometer.core.annotation.Timed;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.data.domain.PageRequest;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Use case interactor for awarding gamification points to bariatric patients.
 *
 * <p>Orchestration:
 * <ol>
 *   <li>Verify tenant context and patient existence</li>
 *   <li>Retrieve current point total from the most recent event record</li>
 *   <li>Compute new total and tier before/after advancement</li>
 *   <li>Persist the new event record (append-only)</li>
 *   <li>Emit Micrometer metrics for points awarded and tier advances</li>
 *   <li>Audit log the event</li>
 *   <li>Return updated gamification profile</li>
 * </ol>
 *
 * // COMPLIANCE: GDPR Art. 5(1)(e) — Points event records are retained per the
 *                clinical center's data retention policy (typically program duration + 5 years).
 */
@Service
public class AddGamificationPointsInteractor implements AddGamificationPointsUseCase {

    private static final Logger log = LoggerFactory.getLogger(AddGamificationPointsInteractor.class);
    private static final int RECENT_EVENTS_COUNT = 10;

    private final PatientRepository patientRepository;
    private final PointsProgramJpaRepository pointsRepository;
    private final AuditLogPort auditLogPort;
    private final Counter pointsAwardedCounter;
    private final Counter tierAdvanceCounter;

    public AddGamificationPointsInteractor(PatientRepository patientRepository,
                                            PointsProgramJpaRepository pointsRepository,
                                            AuditLogPort auditLogPort,
                                            MeterRegistry meterRegistry) {
        this.patientRepository = patientRepository;
        this.pointsRepository = pointsRepository;
        this.auditLogPort = auditLogPort;
        this.pointsAwardedCounter = Counter.builder("bariatric.gamification.points.awarded")
                .description("Total gamification points awarded across all patients")
                .register(meterRegistry);
        this.tierAdvanceCounter = Counter.builder("bariatric.gamification.tier.advances")
                .description("Total tier advancement events")
                .register(meterRegistry);
    }

    /**
     * {@inheritDoc}
     */
    @Override
    @Transactional
    @Timed(value = "bariatric.usecase.gamification.award",
           description = "Time to award gamification points")
    public GamificationResponse awardPoints(PatientId patientId,
                                             TenantId clinicalCenterId,
                                             GamificationEvent event,
                                             UUID referenceId,
                                             UUID awardedBy) {
        // SECURITY: Tenant context validation
        TenantId currentTenant = TenantContextHolder.requireCurrentTenant();
        if (!currentTenant.equals(clinicalCenterId)) {
            throw new com.bariatric.platform.domain.exception.TenantAccessViolationException(
                    awardedBy.toString(),
                    currentTenant.value().toString(),
                    clinicalCenterId.value().toString());
        }

        // Verify patient exists in this tenant
        patientRepository.findById(patientId, clinicalCenterId)
                .orElseThrow(() -> new EntityNotFoundException("Patient", patientId.toString()));

        // Get current point total from most recent event
        Optional<PointsProgramEntity> latestEvent = pointsRepository.findLatestByPatientAndTenant(
                patientId.value(), clinicalCenterId.value());

        int currentTotal = latestEvent.map(PointsProgramEntity::getTotalPointsAfter).orElse(0);
        int pointsToAdd = event.getPoints();
        int newTotal = currentTotal + pointsToAdd;

        PatientTier tierBefore = PatientTier.fromPoints(currentTotal);
        PatientTier tierAfter = PatientTier.fromPoints(newTotal);
        boolean advancedTier = PatientTier.hasTierAdvanced(currentTotal, newTotal);

        // Create and persist the points event record
        PointsProgramEntity pointsEvent = new PointsProgramEntity();
        pointsEvent.setEventId(UUID.randomUUID());
        pointsEvent.setPatientId(patientId.value());
        pointsEvent.setClinicalCenterId(clinicalCenterId.value());
        pointsEvent.setEventType(PointsProgramEntity.GamificationEventJpa.valueOf(event.name()));
        pointsEvent.setPointsAwarded(pointsToAdd);
        pointsEvent.setTotalPointsAfter(newTotal);
        pointsEvent.setTierBefore(tierBefore.name());
        pointsEvent.setTierAfter(tierAfter.name());
        pointsEvent.setTierAdvanced(advancedTier);
        pointsEvent.setReferenceId(referenceId);
        pointsEvent.setAwardedAt(Instant.now());
        pointsEvent.setAwardedBy(awardedBy);

        PointsProgramEntity saved = pointsRepository.save(pointsEvent);

        // Metrics
        pointsAwardedCounter.increment(pointsToAdd);
        if (advancedTier) {
            tierAdvanceCounter.increment();
            log.info("Patient tier advanced: patientId={} from={} to={} totalPoints={}",
                    patientId, tierBefore.name(), tierAfter.name(), newTotal);
        }

        // Audit
        auditLogPort.log(awardedBy, clinicalCenterId.value(),
                "GAMIFICATION_POINTS_AWARDED", "Patient", patientId.toString(),
                org.slf4j.MDC.get("ipHash"), Instant.now());

        log.info("Points awarded: patientId={} event={} points={} newTotal={} tier={}",
                patientId, event.name(), pointsToAdd, newTotal, tierAfter.name());

        // Build updated profile response
        return buildProfileResponse(patientId, clinicalCenterId, newTotal, tierAfter,
                advancedTier, saved);
    }

    // -------------------------------------------------------------------------
    // Private helpers
    // -------------------------------------------------------------------------

    /**
     * Builds the GamificationResponse for the updated profile after a points award.
     *
     * @param patientId    patient identifier
     * @param tenantId     tenant identifier
     * @param totalPoints  new cumulative total
     * @param tier         current tier after award
     * @param advancedTier whether a tier advancement occurred
     * @param savedEvent   the newly persisted event
     * @return populated GamificationResponse
     */
    private GamificationResponse buildProfileResponse(PatientId patientId,
                                                       TenantId tenantId,
                                                       int totalPoints,
                                                       PatientTier tier,
                                                       boolean advancedTier,
                                                       PointsProgramEntity savedEvent) {
        // Compute points to next tier
        PatientTier[] allTiers = PatientTier.values();
        int pointsToNext = 0;
        for (PatientTier t : allTiers) {
            if (t.getMinimumPoints() > totalPoints) {
                pointsToNext = t.getMinimumPoints() - totalPoints;
                break;
            }
        }

        // Compute streak (check-ins in last 30 days as approximation)
        Instant thirtyDaysAgo = Instant.now().minus(30, ChronoUnit.DAYS);
        long checkInsLast30 = pointsRepository.countCheckInsSince(
                patientId.value(), tenantId.value(), thirtyDaysAgo);
        int streakDays = (int) Math.min(checkInsLast30, 30);

        // Load recent events for activity feed
        List<PointsProgramEntity> recentEntities = pointsRepository.findRecentByPatientAndTenant(
                patientId.value(), tenantId.value(), PageRequest.of(0, RECENT_EVENTS_COUNT));

        List<GamificationResponse.RecentEventItem> recentEvents = new ArrayList<>();
        for (PointsProgramEntity e : recentEntities) {
            recentEvents.add(new GamificationResponse.RecentEventItem(
                    e.getEventId(),
                    e.getEventType().name(),
                    e.getPointsAwarded(),
                    e.getTotalPointsAfter(),
                    e.getAwardedAt()));
        }

        return new GamificationResponse(
                patientId.value(),
                tenantId.value(),
                totalPoints,
                tier.name(),
                tier.getDisplayName(),
                pointsToNext,
                streakDays,
                computeBadges(totalPoints, streakDays, recentEntities),
                List.copyOf(recentEvents),
                advancedTier,
                savedEvent.getAwardedAt()
        );
    }

    /**
     * Computes the list of earned badge identifiers based on the patient's
     * engagement history.
     *
     * @param totalPoints     cumulative points total
     * @param streakDays      current streak length
     * @param recentEntities  recent event history
     * @return list of earned badge IDs
     */
    private List<String> computeBadges(int totalPoints, int streakDays,
                                        List<PointsProgramEntity> recentEntities) {
        List<String> badges = new ArrayList<>();

        if (totalPoints >= 10) badges.add("FIRST_POINTS");
        if (streakDays >= 7) badges.add("7_DAY_STREAK");
        if (streakDays >= 30) badges.add("30_DAY_STREAK");
        if (totalPoints >= PatientTier.COMPROMETIDO.getMinimumPoints()) badges.add("TIER_COMPROMETIDO");
        if (totalPoints >= PatientTier.DEDICADO.getMinimumPoints()) badges.add("TIER_DEDICADO");
        if (totalPoints >= PatientTier.CONSISTENTE.getMinimumPoints()) badges.add("TIER_CONSISTENTE");
        if (totalPoints >= PatientTier.EXPERTO.getMinimumPoints()) badges.add("TIER_EXPERTO");
        if (totalPoints >= PatientTier.CAMPEON.getMinimumPoints()) badges.add("TIER_CAMPEON");

        // Check for milestone completion badge
        boolean hasMilestone = recentEntities.stream()
                .anyMatch(e -> e.getEventType() == PointsProgramEntity.GamificationEventJpa.MILESTONE_COMPLETION);
        if (hasMilestone) badges.add("MILESTONE_COMPLETER");

        return List.copyOf(badges);
    }
}
