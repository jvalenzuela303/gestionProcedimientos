package com.bariatric.platform.domain.port.out;

import com.bariatric.platform.domain.model.record.ClinicalRecord;
import com.bariatric.platform.domain.model.record.ClinicalRecordId;
import com.bariatric.platform.domain.model.record.RecordType;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.util.List;
import java.util.Optional;

/**
 * Output port for clinical record persistence operations.
 *
 * <p>Clinical records are append-only: no update or delete operations are exposed.
 * To modify a record, a new version must be created and persisted using {@link #save}.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.312(c)(2) - Mechanism to authenticate electronic PHI
 * // COMPLIANCE: Append-only design prevents unauthorized modification of clinical notes
 */
public interface ClinicalRecordRepository {

    /**
     * Persists a new clinical record version (append-only).
     * Records must never be updated — only new versions are created.
     *
     * @param record the clinical record to persist
     * @return the persisted record
     */
    ClinicalRecord save(ClinicalRecord record);

    /**
     * Finds a specific clinical record version by its ID within a tenant.
     *
     * @param recordId         the clinical record identifier
     * @param clinicalCenterId the tenant scope
     * @return Optional containing the record if found in this tenant
     */
    Optional<ClinicalRecord> findById(ClinicalRecordId recordId, TenantId clinicalCenterId);

    /**
     * Retrieves all clinical records for a patient within a clinical center,
     * ordered by version number ascending (chronological order).
     *
     * @param patientId        the patient whose records are requested
     * @param clinicalCenterId the tenant scope
     * @return ordered list of all record versions for this patient
     */
    List<ClinicalRecord> findByPatientId(PatientId patientId, TenantId clinicalCenterId);

    /**
     * Retrieves all clinical records of a specific type for a patient.
     *
     * @param patientId        the patient
     * @param clinicalCenterId the tenant scope
     * @param recordType       the type of clinical record to filter by
     * @return list of records matching the type, ordered chronologically
     */
    List<ClinicalRecord> findByPatientIdAndType(PatientId patientId, TenantId clinicalCenterId,
                                                 RecordType recordType);

    /**
     * Retrieves the most recent version of each distinct record chain for a patient.
     * Useful for displaying a patient's current clinical summary without showing
     * superseded versions.
     *
     * @param patientId        the patient
     * @param clinicalCenterId the tenant scope
     * @return list of latest-version records per chain
     */
    List<ClinicalRecord> findLatestVersionsByPatientId(PatientId patientId, TenantId clinicalCenterId);
}
