package com.bariatric.platform.infrastructure.persistence.repo;

import com.bariatric.platform.infrastructure.persistence.entity.ExamAttachmentEntity;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

/**
 * Spring Data JPA repository for ExamAttachmentEntity.
 *
 * // SECURITY: Query by clinicalRecordId is scoped to specific record — tenant isolation
 *             is enforced upstream by verifying the record belongs to the current tenant
 *             before invoking this repository.
 */
public interface ExamAttachmentJpaRepository extends JpaRepository<ExamAttachmentEntity, UUID> {

    /**
     * Retrieves all attachments for a specific clinical record version,
     * ordered by upload time (most recent first).
     *
     * @param clinicalRecordId the UUID of the clinical record
     * @return list of attachment entities ordered by uploadedAt descending
     */
    List<ExamAttachmentEntity> findByClinicalRecordIdOrderByUploadedAtDesc(UUID clinicalRecordId);
}
