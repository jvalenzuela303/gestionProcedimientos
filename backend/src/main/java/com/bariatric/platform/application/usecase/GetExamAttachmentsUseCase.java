package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.ExamAttachmentResponse;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.util.List;
import java.util.UUID;

/**
 * Inbound use-case port for retrieving exam attachments for a clinical record.
 *
 * <p>Returns attachment metadata ordered by upload time descending (newest first).
 * The actual file bytes are NOT returned — clients use the attachment ID to request
 * download through a separate secure endpoint if needed.
 *
 * <p>This query is used by clinical staff to review the supporting documentation
 * associated with a patient's clinical record version.
 */
public interface GetExamAttachmentsUseCase {

    /**
     * Returns all attachment metadata records for the given clinical record.
     *
     * @param clinicalRecordId the UUID of the clinical record whose attachments to retrieve
     * @param tenantId         the clinical center scope for tenant isolation
     * @return list of attachment metadata DTOs ordered by uploadedAt descending
     */
    List<ExamAttachmentResponse> getAttachments(UUID clinicalRecordId, TenantId tenantId);
}
