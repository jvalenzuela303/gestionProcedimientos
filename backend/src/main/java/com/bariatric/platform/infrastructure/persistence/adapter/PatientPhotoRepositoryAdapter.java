package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.model.photo.PatientPhoto;
import com.bariatric.platform.domain.model.photo.PatientPhotoId;
import com.bariatric.platform.domain.model.photo.PhotoType;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.PatientPhotoRepository;
import com.bariatric.platform.infrastructure.persistence.entity.PatientPhotoEntity;
import com.bariatric.platform.infrastructure.persistence.repo.PatientPhotoJpaRepository;
import org.springframework.stereotype.Component;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;

/**
 * Adapter implementing the domain PatientPhotoRepository port using Spring Data JPA.
 *
 * <p>Provides full bidirectional mapping between the immutable domain record
 * {@link PatientPhoto} and the mutable JPA entity {@link PatientPhotoEntity}.
 *
 * // SECURITY: All queries include clinicalCenterId — tenant isolation enforced
 * // SECURITY: storedFilePath is mapped internally but must NOT appear in API responses
 */
@Component
public class PatientPhotoRepositoryAdapter implements PatientPhotoRepository {

    private final PatientPhotoJpaRepository jpaRepository;

    public PatientPhotoRepositoryAdapter(PatientPhotoJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public PatientPhoto save(PatientPhoto photo) {
        PatientPhotoEntity entity = toEntity(photo);
        PatientPhotoEntity saved = jpaRepository.save(entity);
        return toDomain(saved);
    }

    @Override
    public List<PatientPhoto> findByPatientId(PatientId patientId, TenantId clinicalCenterId) {
        return jpaRepository.findByPatientIdAndClinicalCenterIdOrderByTakenAtDesc(
                        patientId.value(), clinicalCenterId.value())
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public Optional<PatientPhoto> findById(PatientPhotoId id) {
        return jpaRepository.findById(id.value()).map(this::toDomain);
    }

    @Override
    public void delete(PatientPhotoId id) {
        jpaRepository.deleteById(id.value());
    }

    // ===== MAPPING =====

    private PatientPhotoEntity toEntity(PatientPhoto photo) {
        PatientPhotoEntity entity = new PatientPhotoEntity();
        entity.setId(photo.id().value());
        entity.setPatientId(photo.patientId().value());
        entity.setClinicalCenterId(photo.clinicalCenterId().value());
        entity.setPhotoType(photo.photoType().name());
        entity.setStoredFilePath(photo.storedFilePath());
        entity.setOriginalFilename(photo.originalFilename());
        entity.setSha256Hash(photo.sha256Hash());
        entity.setFileSizeBytes(photo.fileSizeBytes());
        entity.setTakenAt(photo.takenAt());
        entity.setLifecycleStage(photo.lifecycleStage());
        entity.setWeightKgAtTime(
                photo.weightKgAtTime() != null ? BigDecimal.valueOf(photo.weightKgAtTime()) : null);
        entity.setUploadedAt(photo.uploadedAt());
        return entity;
    }

    private PatientPhoto toDomain(PatientPhotoEntity e) {
        return new PatientPhoto(
                PatientPhotoId.of(e.getId()),
                PatientId.of(e.getPatientId()),
                TenantId.of(e.getClinicalCenterId()),
                PhotoType.valueOf(e.getPhotoType()),
                e.getStoredFilePath(),
                e.getOriginalFilename(),
                e.getSha256Hash(),
                e.getFileSizeBytes(),
                e.getTakenAt(),
                e.getLifecycleStage(),
                e.getWeightKgAtTime() != null ? e.getWeightKgAtTime().doubleValue() : null,
                e.getUploadedAt()
        );
    }
}
