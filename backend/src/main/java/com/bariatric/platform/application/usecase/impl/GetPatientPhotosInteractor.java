package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.PatientPhotoResponse;
import com.bariatric.platform.application.usecase.GetPatientPhotosUseCase;
import com.bariatric.platform.domain.model.photo.PatientPhoto;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.PatientPhotoRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;

/**
 * Interactor implementing the {@link GetPatientPhotosUseCase}.
 *
 * <p>Retrieves progress photo metadata for a patient, ordered by capture date descending.
 * No file bytes are returned — only the metadata needed for the client to render a
 * timeline view of the patient's physical transformation.
 *
 * // SECURITY: storedFilePath is never included in the response DTO
 * // COMPLIANCE: HIPAA — tenant isolation enforced via clinicalCenterId in all queries
 */
@Service
public class GetPatientPhotosInteractor implements GetPatientPhotosUseCase {

    private final PatientPhotoRepository patientPhotoRepository;

    public GetPatientPhotosInteractor(PatientPhotoRepository patientPhotoRepository) {
        this.patientPhotoRepository = patientPhotoRepository;
    }

    @Override
    @Transactional(readOnly = true)
    public List<PatientPhotoResponse> getPhotos(PatientId patientId, TenantId tenantId) {
        return patientPhotoRepository.findByPatientId(patientId, tenantId)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    /**
     * Maps a domain PatientPhoto record to the API response DTO.
     * storedFilePath is intentionally excluded from the response.
     *
     * // SECURITY: storedFilePath never included — prevents server path disclosure
     */
    private PatientPhotoResponse toResponse(PatientPhoto photo) {
        return new PatientPhotoResponse(
                photo.id().value(),
                photo.patientId().value(),
                photo.photoType().name(),
                photo.sha256Hash(),
                photo.fileSizeBytes(),
                photo.takenAt(),
                photo.lifecycleStage(),
                photo.weightKgAtTime(),
                photo.uploadedAt()
        );
    }
}
