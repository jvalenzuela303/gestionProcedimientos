package com.bariatric.platform.application.usecase;

import com.bariatric.platform.application.dto.response.PatientPhotoResponse;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.util.List;

/**
 * Inbound use-case port for retrieving a patient's progress photo history.
 *
 * <p>Returns photo metadata ordered by capture date descending (newest first).
 * The actual file bytes are NOT returned — clients use the photo ID to request
 * download through a separate secure endpoint if needed.
 *
 * <p>This query is used by clinical staff to review a patient's physical transformation
 * timeline and by patients to track their own progress.
 */
public interface GetPatientPhotosUseCase {

    /**
     * Returns all progress photo metadata records for the given patient.
     *
     * @param patientId the patient whose photo history to retrieve
     * @param tenantId  the clinical center scope for tenant isolation
     * @return list of photo metadata DTOs ordered by takenAt descending
     */
    List<PatientPhotoResponse> getPhotos(PatientId patientId, TenantId tenantId);
}
