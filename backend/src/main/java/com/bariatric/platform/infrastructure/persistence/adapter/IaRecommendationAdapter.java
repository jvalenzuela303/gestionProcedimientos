package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.model.recommendation.ClinicalClassification;
import com.bariatric.platform.domain.model.recommendation.IaRecommendation;
import com.bariatric.platform.domain.model.recommendation.RecommendationId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.IaRecommendationRepository;
import com.bariatric.platform.infrastructure.persistence.entity.IaRecommendationEntity;
import com.bariatric.platform.infrastructure.persistence.repo.IaRecommendationJpaRepository;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Optional;

/**
 * Persistence adapter implementing {@link IaRecommendationRepository} using Spring Data JPA.
 *
 * <p>This adapter translates between the domain's {@link IaRecommendation} record
 * and the JPA {@link IaRecommendationEntity}. It is the only component that
 * knows about the persistence model for AI recommendations.
 *
 * <p>Save semantics:
 * <ul>
 *   <li>If the recommendation does not exist: creates a new entity (full insert)</li>
 *   <li>If the recommendation exists: updates only the mutable review fields
 *       ({@code reviewedByDoctor}, {@code doctorNotes}, {@code reviewedAt}).
 *       All other fields are immutable after creation.</li>
 * </ul>
 *
 * // SECURITY: All find methods include the tenantId in their queries.
 *              This adapter never bypasses tenant isolation.
 */
@Component
public class IaRecommendationAdapter implements IaRecommendationRepository {

    private final IaRecommendationJpaRepository jpaRepository;

    public IaRecommendationAdapter(IaRecommendationJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    /**
     * {@inheritDoc}
     *
     * <p>If a recommendation with this ID already exists, only the review fields are
     * updated. This enforces the domain invariant that AI recommendations are immutable
     * except for the physician review fields.
     */
    @Override
    public IaRecommendation save(IaRecommendation recommendation) {
        Optional<IaRecommendationEntity> existing =
                jpaRepository.findByIdAndTenant(
                        recommendation.recommendationId().value(),
                        recommendation.clinicalCenterId().value());

        IaRecommendationEntity entity;
        if (existing.isPresent()) {
            // Update only mutable review fields
            entity = existing.get();
            entity.setReviewedByDoctor(recommendation.reviewedByDoctor());
            entity.setDoctorNotes(recommendation.doctorNotes());
            entity.setReviewedAt(recommendation.reviewedAt());
        } else {
            // Create new entity from domain record
            entity = toEntity(recommendation);
        }

        IaRecommendationEntity saved = jpaRepository.save(entity);
        return toDomain(saved);
    }

    @Override
    public List<IaRecommendation> findPendingReview(TenantId tenantId) {
        return jpaRepository.findPendingReview(tenantId.value())
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public Optional<IaRecommendation> findById(RecommendationId recommendationId, TenantId tenantId) {
        return jpaRepository.findByIdAndTenant(recommendationId.value(), tenantId.value())
                .map(this::toDomain);
    }

    @Override
    public List<IaRecommendation> findByPatient(PatientId patientId, TenantId tenantId) {
        return jpaRepository.findByPatientAndTenant(patientId.value(), tenantId.value())
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public long countPendingReview(TenantId tenantId) {
        return jpaRepository.countPendingReview(tenantId.value());
    }

    // -------------------------------------------------------------------------
    // Mapping methods
    // -------------------------------------------------------------------------

    private IaRecommendationEntity toEntity(IaRecommendation domain) {
        IaRecommendationEntity entity = new IaRecommendationEntity();
        entity.setRecommendationId(domain.recommendationId().value());
        entity.setPatientId(domain.patientId().value());
        entity.setClinicalCenterId(domain.clinicalCenterId().value());
        entity.setDoctorId(domain.doctorId());
        entity.setModelVersion(domain.modelVersion());
        entity.setPromptHash(domain.promptHash());
        entity.setRawOutput(domain.rawOutput());
        entity.setClinicalClassification(mapClassification(domain.clinicalClassification()));
        entity.setConfidence(domain.confidence());
        entity.setReviewedByDoctor(domain.reviewedByDoctor());
        entity.setDoctorNotes(domain.doctorNotes());
        entity.setGeneratedAt(domain.generatedAt());
        entity.setReviewedAt(domain.reviewedAt());
        return entity;
    }

    private IaRecommendation toDomain(IaRecommendationEntity entity) {
        return new IaRecommendation(
                RecommendationId.of(entity.getRecommendationId()),
                PatientId.of(entity.getPatientId()),
                TenantId.of(entity.getClinicalCenterId()),
                entity.getDoctorId(),
                entity.getModelVersion(),
                entity.getPromptHash(),
                entity.getRawOutput(),
                mapClassificationToDomain(entity.getClinicalClassification()),
                entity.getConfidence(),
                entity.isReviewedByDoctor(),
                entity.getDoctorNotes(),
                entity.getGeneratedAt(),
                entity.getReviewedAt()
        );
    }

    private IaRecommendationEntity.ClinicalClassificationJpa mapClassification(
            ClinicalClassification domain) {
        return IaRecommendationEntity.ClinicalClassificationJpa.valueOf(domain.name());
    }

    private ClinicalClassification mapClassificationToDomain(
            IaRecommendationEntity.ClinicalClassificationJpa jpa) {
        return ClinicalClassification.valueOf(jpa.name());
    }
}
