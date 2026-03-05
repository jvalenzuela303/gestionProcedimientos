package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.response.PatientPhotoResponse;
import com.bariatric.platform.application.usecase.GetPatientPhotosUseCase;
import com.bariatric.platform.application.usecase.UploadPatientPhotoUseCase;
import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.model.photo.PatientPhotoId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.PatientPhotoRepository;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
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
 * REST controller for patient progress photo management.
 *
 * <p>Progress photos are a standard clinical tool in bariatric programs. Photos are taken
 * at defined lifecycle stages and from three angles (FRONT, SIDE, BACK) to document
 * physical transformation objectively.
 *
 * <p>The upload endpoint accepts multipart/form-data with the JPEG file and metadata.
 * The GET endpoint returns only metadata — the actual file bytes are never served
 * through this controller (a separate download endpoint would be needed for that).
 *
 * // COMPLIANCE: HIPAA — photos are PHI; all endpoints require authentication.
 *               storedFilePath is never included in any response body.
 * // SECURITY: File upload size is controlled via spring.servlet.multipart config
 */
@RestController
@RequestMapping("/api/v1")
public class PatientPhotoController {

    private final UploadPatientPhotoUseCase uploadPatientPhotoUseCase;
    private final GetPatientPhotosUseCase getPatientPhotosUseCase;
    private final PatientPhotoRepository patientPhotoRepository;

    public PatientPhotoController(UploadPatientPhotoUseCase uploadPatientPhotoUseCase,
                                   GetPatientPhotosUseCase getPatientPhotosUseCase,
                                   PatientPhotoRepository patientPhotoRepository) {
        this.uploadPatientPhotoUseCase = uploadPatientPhotoUseCase;
        this.getPatientPhotosUseCase = getPatientPhotosUseCase;
        this.patientPhotoRepository = patientPhotoRepository;
    }

    /**
     * Uploads a new progress photo for a patient.
     *
     * <p>Accepts multipart/form-data. The client must provide all metadata fields
     * alongside the JPEG binary. The SHA-256 hash is verified server-side against
     * the received bytes before the file is accepted.
     *
     * POST /api/v1/photos
     * Required roles: PATIENT, NURSE, DOCTOR, ADMIN
     *
     * @param patientId      UUID string of the patient
     * @param file           the JPEG file binary
     * @param photoType      angle: FRONT, SIDE, or BACK
     * @param sha256Hash     SHA-256 hex digest of the file computed by the client
     * @param takenAt        ISO-8601 UTC timestamp of when the photo was taken
     * @param lifecycleStage bariatric lifecycle stage label
     * @param weightKgAtTime patient weight in kg at photo time (optional)
     * @return HTTP 201 with the persisted photo metadata
     */
    @PostMapping("/photos")
    @PreAuthorize("hasAnyRole('PATIENT', 'NURSE', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<PatientPhotoResponse> uploadPhoto(
            @RequestParam("patientId") String patientId,
            @RequestParam("file") MultipartFile file,
            @RequestParam("photoType") String photoType,
            @RequestParam("sha256Hash") String sha256Hash,
            @RequestParam("takenAt") String takenAt,
            @RequestParam("lifecycleStage") String lifecycleStage,
            @RequestParam(value = "weightKgAtTime", required = false) Double weightKgAtTime) {

        TenantId tenantId = TenantContextHolder.requireCurrentTenant();

        PatientPhotoResponse response = uploadPatientPhotoUseCase.upload(
                UUID.fromString(patientId),
                file,
                photoType,
                sha256Hash,
                takenAt,
                lifecycleStage,
                weightKgAtTime,
                tenantId
        );

        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    /**
     * Retrieves all progress photo metadata for a patient.
     *
     * <p>Returns metadata only — no file bytes. Results are ordered by takenAt
     * descending (most recent first).
     *
     * GET /api/v1/patients/{patientId}/photos
     * Required roles: PATIENT, NURSE, DOCTOR, ADMIN
     *
     * @param patientId the patient's UUID
     * @return HTTP 200 with the list of photo metadata records
     */
    @GetMapping("/patients/{patientId}/photos")
    @PreAuthorize("hasAnyRole('PATIENT', 'NURSE', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<List<PatientPhotoResponse>> getPhotos(
            @PathVariable UUID patientId) {

        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        List<PatientPhotoResponse> photos =
                getPatientPhotosUseCase.getPhotos(PatientId.of(patientId), tenantId);
        return ResponseEntity.ok(photos);
    }

    /**
     * Deletes a patient progress photo record.
     *
     * <p>Removes both the metadata record and the physical file on disk.
     * Used to support GDPR right-to-erasure requests or to remove erroneous uploads.
     *
     * DELETE /api/v1/photos/{photoId}
     * Required roles: NURSE, DOCTOR, ADMIN
     *
     * @param photoId the UUID of the photo to delete
     * @return HTTP 204 No Content on success
     */
    @DeleteMapping("/photos/{photoId}")
    @PreAuthorize("hasAnyRole('NURSE', 'DOCTOR', 'ADMIN')")
    public ResponseEntity<Void> deletePhoto(@PathVariable UUID photoId) {
        PatientPhotoId id = PatientPhotoId.of(photoId);

        // Verify the photo exists before attempting deletion
        patientPhotoRepository.findById(id)
                .orElseThrow(() -> new EntityNotFoundException("PatientPhoto", photoId.toString()));

        patientPhotoRepository.delete(id);
        return ResponseEntity.noContent().build();
    }
}
