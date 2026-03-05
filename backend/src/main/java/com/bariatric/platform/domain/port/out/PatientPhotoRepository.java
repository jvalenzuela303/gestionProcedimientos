package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.photo.PatientPhoto;
import com.bariatric.platform.domain.model.photo.PatientPhotoId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.util.List;
import java.util.Optional;

/**
 * Output port for patient progress photo persistence operations.
 *
 * <p>Photos are written once and queried by patient. Deletion is supported to satisfy
 * GDPR right-to-erasure requirements — the adapter implementation must delete both
 * the metadata record and the physical file on the filesystem.
 *
 * // COMPLIANCE: HIPAA — all queries must include clinicalCenterId for tenant isolation.
 *               Photos are PHI; the adapter must never expose stored file paths.
 */
public interface PatientPhotoRepository {

    /**
     * Persists a new photo metadata record.
     *
     * <p>Called after the file has been successfully written to the filesystem.
     * The {@code storedFilePath} in the domain record must be the path written.
     *
     * @param photo the photo metadata to persist
     * @return the persisted photo record
     */
    PatientPhoto save(PatientPhoto photo);

    /**
     * Retrieves all progress photos for a patient, ordered by {@code takenAt} descending.
     *
     * @param patientId        the patient whose photos to retrieve
     * @param clinicalCenterId the tenant scope — MANDATORY for data isolation
     * @return list of photo metadata records, newest first
     */
    List<PatientPhoto> findByPatientId(PatientId patientId, TenantId clinicalCenterId);

    /**
     * Retrieves a single photo metadata record by its ID.
     *
     * @param id the photo ID
     * @return Optional containing the photo if found
     */
    Optional<PatientPhoto> findById(PatientPhotoId id);

    /**
     * Deletes a photo metadata record by ID.
     *
     * <p>Note: the caller is responsible for also deleting the physical file at
     * {@code PatientPhoto.storedFilePath()} before calling this method,
     * or the adapter implementation handles it if it has access to the path.
     *
     * // COMPLIANCE: GDPR Art. 17 — physical deletion supports right-to-erasure
     *
     * @param id the ID of the photo record to delete
     */
    void delete(PatientPhotoId id);
}
