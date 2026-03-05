package com.bariatric.platform.domain.model.record;

/**
 * Enumeration of supported file types for exam attachments linked to clinical records.
 *
 * <p>Bariatric programs generate multiple categories of diagnostic documents:
 * <ul>
 *   <li>PDF — lab reports, dietary plans, psychological evaluations, consent forms</li>
 *   <li>DICOM — radiology studies (abdominal ultrasound, upper GI series, chest X-ray)</li>
 *   <li>IMAGE — endoscopy screenshots, wound photos, non-DICOM scans (JPEG/PNG)</li>
 *   <li>OTHER — miscellaneous clinical documents that don't fit the above categories</li>
 * </ul>
 *
 * <p>File type is used to determine the appropriate viewer in the clinical UI
 * and to apply type-specific processing (e.g., DICOM metadata extraction).
 */
public enum AttachmentFileType {

    /**
     * Portable Document Format — covers lab results, reports, consent forms, dietary plans.
     */
    PDF,

    /**
     * Digital Imaging and Communications in Medicine — radiology and imaging studies.
     */
    DICOM,

    /**
     * Raster image (JPEG, PNG, etc.) — endoscopy screenshots, wound photos, non-DICOM scans.
     */
    IMAGE,

    /**
     * Any other clinical document that does not fit the standard categories above.
     */
    OTHER
}
