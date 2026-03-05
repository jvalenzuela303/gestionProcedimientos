package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.ExamAttachmentResponse;
import com.bariatric.platform.application.usecase.GetExamAttachmentsUseCase;
import com.bariatric.platform.domain.model.record.ClinicalRecordId;
import com.bariatric.platform.domain.model.record.ExamAttachment;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.ExamAttachmentRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.UUID;

/**
 * Interactor implementing the {@link GetExamAttachmentsUseCase}.
 *
 * <p>Retrieves exam attachment metadata for a specific clinical record version,
 * ordered by upload time descending. No file bytes are returned — only the metadata
 * needed for the clinical UI to render an attachment list with download links.
 *
 * // SECURITY: storedFilePath is never included in the response DTO
 * // COMPLIANCE: HIPAA — tenant isolation enforced at the controller layer before
 *               this interactor is invoked (clinical record must belong to current tenant)
 */
@Service
public class GetExamAttachmentsInteractor implements GetExamAttachmentsUseCase {

    private final ExamAttachmentRepository examAttachmentRepository;

    public GetExamAttachmentsInteractor(ExamAttachmentRepository examAttachmentRepository) {
        this.examAttachmentRepository = examAttachmentRepository;
    }

    @Override
    @Transactional(readOnly = true)
    public List<ExamAttachmentResponse> getAttachments(UUID clinicalRecordId, TenantId tenantId) {
        return examAttachmentRepository
                .findByClinicalRecordId(ClinicalRecordId.of(clinicalRecordId), tenantId)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    /**
     * Maps a domain ExamAttachment record to the API response DTO.
     * storedFilePath is intentionally excluded from the response.
     *
     * // SECURITY: storedFilePath never included — prevents server path disclosure
     */
    private ExamAttachmentResponse toResponse(ExamAttachment attachment) {
        return new ExamAttachmentResponse(
                attachment.id().value(),
                attachment.clinicalRecordId().value(),
                attachment.patientId().value(),
                attachment.fileType().name(),
                attachment.originalFilename(),
                attachment.sha256Hash(),
                attachment.fileSizeBytes(),
                attachment.uploadedAt(),
                attachment.uploadedBy()
        );
    }
}
