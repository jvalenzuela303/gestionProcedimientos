package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.response.ExamAttachmentResponse;
import com.bariatric.platform.application.usecase.GetExamAttachmentsUseCase;
import com.bariatric.platform.application.usecase.UploadExamAttachmentUseCase;
import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.model.record.AttachmentId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.ExamAttachmentRepository;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.multipart.MultipartFile;

import java.util.List;
import java.util.UUID;

/**
 * REST controller for exam attachment management on clinical records.
 *
 * <p>Doctors and nurses upload diagnostic files (PDFs, DICOM images, lab results)
 * as attachments to specific clinical record versions. These files provide the
 * objective evidence supporting clinical decisions documented in the record.
 *
 * <p>The upload endpoint accepts multipart/form-data with the file binary and
 * type metadata. The GET endpoint returns only metadata — file bytes are served
 * separately via a secure download endpoint.
 *
 * // COMPLIANCE: HIPAA — attachments are PHI; all endpoints require authentication.
 *               storedFilePath is never included in any response body.
 *               uploadedBy is captured from the JWT principal for audit trail.
 * // SECURITY: File upload size is controlled via spring.servlet.multipart config
 */
@RestController
@RequestMapping("/api/v1/patients/{patientId}/records/{recordId}/attachments")
public class ExamAttachmentController {

    private final UploadExamAttachmentUseCase uploadExamAttachmentUseCase;
    private final GetExamAttachmentsUseCase getExamAttachmentsUseCase;
    private final ExamAttachmentRepository examAttachmentRepository;

    public ExamAttachmentController(UploadExamAttachmentUseCase uploadExamAttachmentUseCase,
                                     GetExamAttachmentsUseCase getExamAttachmentsUseCase,
                                     ExamAttachmentRepository examAttachmentRepository) {
        this.uploadExamAttachmentUseCase = uploadExamAttachmentUseCase;
        this.getExamAttachmentsUseCase = getExamAttachmentsUseCase;
        this.examAttachmentRepository = examAttachmentRepository;
    }

    /**
     * Uploads a diagnostic file and attaches it to the specified clinical record.
     *
     * <p>Accepts multipart/form-data. The authenticated user's UUID is captured from
     * the JWT principal (via {@code SecurityContextHolder}) to populate the audit trail.
     *
     * POST /api/v1/patients/{patientId}/records/{recordId}/attachments
     * Required roles: NURSE, DOCTOR, ADMIN
     *
     * @param patientId the patient's UUID (path variable)
     * @param recordId  the clinical record's UUID (path variable)
     * @param file      the diagnostic file binary
     * @param fileType  the file type: PDF, DICOM, IMAGE, or OTHER
     * @return HTTP 201 with the persisted attachment metadata
     */
    @PostMapping
    @PreAuthorize("hasAnyRole('NURSE', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<ExamAttachmentResponse> uploadAttachment(
            @PathVariable UUID patientId,
            @PathVariable UUID recordId,
            @RequestParam("file") MultipartFile file,
            @RequestParam("fileType") String fileType) {

        TenantId tenantId = TenantContextHolder.requireCurrentTenant();

        // SECURITY: Authenticated user ID extracted from JWT principal for audit trail
        // SecurityContextHolder.getContext().getAuthentication().getName() returns the userId
        // as set by the JwtAuthenticationFilter from the JWT 'sub' claim
        String principalName = SecurityContextHolder.getContext()
                .getAuthentication()
                .getName();
        UUID uploadedBy = UUID.fromString(principalName);

        ExamAttachmentResponse response = uploadExamAttachmentUseCase.upload(
                recordId,
                patientId,
                file,
                fileType,
                uploadedBy,
                tenantId
        );

        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    /**
     * Retrieves all exam attachment metadata for a specific clinical record.
     *
     * <p>Returns metadata only — no file bytes. Results are ordered by upload time
     * descending (most recent first).
     *
     * GET /api/v1/patients/{patientId}/records/{recordId}/attachments
     * Required roles: PATIENT, NURSE, DOCTOR, ADMIN
     *
     * @param patientId the patient's UUID (path variable, used for URL scoping)
     * @param recordId  the clinical record's UUID
     * @return HTTP 200 with the list of attachment metadata records
     */
    @GetMapping
    @PreAuthorize("hasAnyRole('PATIENT', 'NURSE', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<List<ExamAttachmentResponse>> getAttachments(
            @PathVariable UUID patientId,
            @PathVariable UUID recordId) {

        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        List<ExamAttachmentResponse> attachments =
                getExamAttachmentsUseCase.getAttachments(recordId, tenantId);
        return ResponseEntity.ok(attachments);
    }

    /**
     * Deletes an exam attachment record and its associated file.
     *
     * <p>Used to support GDPR right-to-erasure requests or to remove erroneously
     * uploaded files. Only privileged clinical roles may delete attachments.
     *
     * DELETE /api/v1/patients/{patientId}/records/{recordId}/attachments/{attachmentId}
     * Required roles: NURSE, DOCTOR, ADMIN
     *
     * @param patientId    the patient's UUID (path variable, used for URL scoping)
     * @param recordId     the clinical record's UUID (path variable, used for URL scoping)
     * @param attachmentId the UUID of the attachment to delete
     * @return HTTP 204 No Content on success
     */
    @DeleteMapping("/{attachmentId}")
    @PreAuthorize("hasAnyRole('NURSE', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<Void> deleteAttachment(
            @PathVariable UUID patientId,
            @PathVariable UUID recordId,
            @PathVariable UUID attachmentId) {

        AttachmentId id = AttachmentId.of(attachmentId);

        // Verify the attachment exists before attempting deletion
        examAttachmentRepository.findById(id)
                .orElseThrow(() -> new EntityNotFoundException("ExamAttachment", attachmentId.toString()));

        examAttachmentRepository.delete(id);
        return ResponseEntity.noContent().build();
    }
}
