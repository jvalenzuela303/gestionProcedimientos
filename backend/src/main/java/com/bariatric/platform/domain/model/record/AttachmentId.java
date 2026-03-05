package com.bariatric.platform.domain.model.record;

import java.util.UUID;

/**
 * Strongly-typed identity for an ExamAttachment in the bariatric domain.
 *
 * <p>Exam attachments link diagnostic files (PDFs, DICOM images, lab results)
 * to specific clinical record versions. Using a typed ID prevents accidental
 * identity confusion with other entities in the clinical record aggregate.
 *
 * // COMPLIANCE: HIPAA — AttachmentId is a synthetic identifier; contains no PHI
 */
public record AttachmentId(UUID value) {

    /**
     * Canonical constructor — validates that the UUID is not null.
     */
    public AttachmentId {
        if (value == null) {
            throw new IllegalArgumentException("AttachmentId value must not be null");
        }
    }

    /**
     * Factory method to generate a new random AttachmentId.
     *
     * @return a new AttachmentId backed by a random UUID
     */
    public static AttachmentId generate() {
        return new AttachmentId(UUID.randomUUID());
    }

    /**
     * Reconstruct an AttachmentId from a persisted UUID.
     *
     * @param value the UUID
     * @return an AttachmentId instance
     */
    public static AttachmentId of(UUID value) {
        return new AttachmentId(value);
    }

    /**
     * Reconstruct an AttachmentId from a persisted UUID string.
     *
     * @param value the UUID string representation
     * @return an AttachmentId instance
     */
    public static AttachmentId of(String value) {
        return new AttachmentId(UUID.fromString(value));
    }

    @Override
    public String toString() {
        return value.toString();
    }
}
