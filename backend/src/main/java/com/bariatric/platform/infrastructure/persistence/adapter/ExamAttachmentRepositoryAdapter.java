package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.model.record.AttachmentFileType;
import com.bariatric.platform.domain.model.record.AttachmentId;
import com.bariatric.platform.domain.model.record.ClinicalRecordId;
import com.bariatric.platform.domain.model.record.ExamAttachment;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.ExamAttachmentRepository;
import com.bariatric.platform.infrastructure.persistence.entity.ExamAttachmentEntity;
import com.bariatric.platform.infrastructure.persistence.repo.ExamAttachmentJpaRepository;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Optional;

/**
 * Adapter implementing the domain ExamAttachmentRepository port using Spring Data JPA.
 *
 * <p>Provides full bidirectional mapping between the immutable domain record
 * {@link ExamAttachment} and the mutable JPA entity {@link ExamAttachmentEntity}.
 *
 * // SECURITY: All queries are scoped to specific clinical record IDs — tenant isolation
 *             is enforced at the use case layer before invoking this adapter
 * // SECURITY: storedFilePath is mapped internally but must NOT appear in API responses
 */
@Component
public class ExamAttachmentRepositoryAdapter implements ExamAttachmentRepository {

    private final ExamAttachmentJpaRepository jpaRepository;

    public ExamAttachmentRepositoryAdapter(ExamAttachmentJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public ExamAttachment save(ExamAttachment attachment) {
        ExamAttachmentEntity entity = toEntity(attachment);
        ExamAttachmentEntity saved = jpaRepository.save(entity);
        return toDomain(saved);
    }

    @Override
    public List<ExamAttachment> findByClinicalRecordId(ClinicalRecordId recordId, TenantId tenantId) {
        return jpaRepository.findByClinicalRecordIdOrderByUploadedAtDesc(recordId.value())
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public Optional<ExamAttachment> findById(AttachmentId id) {
        return jpaRepository.findById(id.value()).map(this::toDomain);
    }

    @Override
    public void delete(AttachmentId id) {
        jpaRepository.deleteById(id.value());
    }

    // ===== MAPPING =====

    private ExamAttachmentEntity toEntity(ExamAttachment attachment) {
        ExamAttachmentEntity entity = new ExamAttachmentEntity();
        entity.setId(attachment.id().value());
        entity.setClinicalRecordId(attachment.clinicalRecordId().value());
        entity.setPatientId(attachment.patientId().value());
        entity.setClinicalCenterId(attachment.clinicalCenterId().value());
        entity.setFileType(attachment.fileType().name());
        entity.setOriginalFilename(attachment.originalFilename());
        entity.setStoredFilePath(attachment.storedFilePath());
        entity.setSha256Hash(attachment.sha256Hash());
        entity.setFileSizeBytes(attachment.fileSizeBytes());
        entity.setUploadedAt(attachment.uploadedAt());
        entity.setUploadedBy(attachment.uploadedBy());
        return entity;
    }

    private ExamAttachment toDomain(ExamAttachmentEntity e) {
        return new ExamAttachment(
                AttachmentId.of(e.getId()),
                ClinicalRecordId.of(e.getClinicalRecordId()),
                PatientId.of(e.getPatientId()),
                TenantId.of(e.getClinicalCenterId()),
                AttachmentFileType.valueOf(e.getFileType()),
                e.getOriginalFilename(),
                e.getStoredFilePath(),
                e.getSha256Hash(),
                e.getFileSizeBytes(),
                e.getUploadedAt(),
                e.getUploadedBy()
        );
    }
}
