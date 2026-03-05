package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.record.AttachmentId;
import com.bariatric.platform.domain.model.record.ClinicalRecordId;
import com.bariatric.platform.domain.model.record.ExamAttachment;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.util.List;
import java.util.Optional;

/**
 * Output port for exam attachment persistence operations.
 *
 * <p>Exam attachments are immutable once uploaded — they represent evidentiary
 * documentation for clinical decisions. The port exposes save, query, and delete
 * operations. Deletion is permitted only for GDPR right-to-erasure compliance
 * and must include removal of the physical file.
 *
 * // COMPLIANCE: HIPAA — all queries must include clinicalCenterId for tenant isolation.
 *               Attachments are PHI; the adapter must never expose stored file paths.
 */
public interface ExamAttachmentRepository {

    /**
     * Persists a new exam attachment metadata record.
     *
     * <p>Called after the file has been successfully written to the filesystem.
     *
     * @param attachment the attachment metadata to persist
     * @return the persisted attachment record
     */
    ExamAttachment save(ExamAttachment attachment);

    /**
     * Retrieves all attachments for a clinical record version, ordered by
     * {@code uploadedAt} descending.
     *
     * @param recordId the clinical record whose attachments to retrieve
     * @param tenantId the tenant scope — MANDATORY for data isolation
     * @return list of attachment metadata records, newest first
     */
    List<ExamAttachment> findByClinicalRecordId(ClinicalRecordId recordId, TenantId tenantId);

    /**
     * Retrieves a single attachment metadata record by its ID.
     *
     * @param id the attachment ID
     * @return Optional containing the attachment if found
     */
    Optional<ExamAttachment> findById(AttachmentId id);

    /**
     * Deletes an attachment metadata record by ID.
     *
     * // COMPLIANCE: GDPR Art. 17 — physical file deletion supports right-to-erasure
     *
     * @param id the ID of the attachment record to delete
     */
    void delete(AttachmentId id);
}
