package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.ExamAttachmentResponse;
import com.bariatric.platform.domain.model.shared.TenantId;
import org.springframework.web.multipart.MultipartFile;

import java.util.UUID;

/**
 * Inbound use-case port for attaching a diagnostic file to a clinical record.
 *
 * <p>Handles the complete upload pipeline: file integrity verification via SHA-256,
 * filesystem persistence, and metadata storage. The attachment becomes part of the
 * evidentiary record supporting the clinical decision documented in the linked record.
 *
 * <p>Exam attachments are clinically critical — they provide the objective evidence
 * (lab results, radiology reports, endoscopy images) that informs clinical decision-making
 * in the bariatric pre-operative and post-operative phases.
 */
public interface UploadExamAttachmentUseCase {

    /**
     * Receives a diagnostic file upload, verifies its integrity, persists the file,
     * and stores the metadata linked to the specified clinical record.
     *
     * @param clinicalRecordId the UUID of the clinical record this attachment supports
     * @param patientId        the UUID of the patient this record belongs to
     * @param file             the multipart file (PDF, DICOM, image, etc.)
     * @param fileType         the type string: PDF, DICOM, IMAGE, or OTHER
     * @param uploadedBy       UUID of the authenticated user performing the upload
     * @param tenantId         the clinical center scope for tenant isolation
     * @return the persisted attachment metadata as a response DTO (no file path exposed)
     * @throws IllegalArgumentException if fileType is invalid, file is empty,
     *                                  or SHA-256 hash does not match the received bytes
     */
    ExamAttachmentResponse upload(UUID clinicalRecordId,
                                  UUID patientId,
                                  MultipartFile file,
                                  String fileType,
                                  UUID uploadedBy,
                                  TenantId tenantId);
}
