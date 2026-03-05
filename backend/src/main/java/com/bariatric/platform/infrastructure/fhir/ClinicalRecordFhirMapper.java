package com.bariatric.platform.infrastructure.fhir;

import org.hl7.fhir.r4.model.Attachment;
import org.hl7.fhir.r4.model.CodeableConcept;
import org.hl7.fhir.r4.model.Coding;
import org.hl7.fhir.r4.model.DateTimeType;
import org.hl7.fhir.r4.model.DocumentReference;
import org.hl7.fhir.r4.model.Enumerations;
import org.hl7.fhir.r4.model.Extension;
import org.hl7.fhir.r4.model.Identifier;
import org.hl7.fhir.r4.model.Meta;
import org.hl7.fhir.r4.model.Reference;
import org.hl7.fhir.r4.model.StringType;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Component;

import java.util.Date;
import java.util.UUID;

/**
 * FHIR R4 mapper for bariatric clinical records.
 *
 * <p>Maps a clinical record to a FHIR R4 {@code DocumentReference} resource.
 * DocumentReference is the appropriate FHIR type for clinical narrative documents
 * such as evolution notes, consultation summaries, and progress records.
 *
 * <p>FHIR LOINC coding:
 * <ul>
 *   <li>11506-3: Progress note (evolution note)</li>
 *   <li>34109-9: Note (general clinical note)</li>
 * </ul>
 *
 * <p>The evolution text is encrypted at rest. The FHIR resource contains a reference
 * to the document rather than the decrypted content, unless the caller requests
 * the "everything" bundle which triggers explicit decryption for authorized users.
 *
 * // COMPLIANCE: HIPAA §164.312(a)(1) — Access control: clinical record FHIR endpoints
 *                require DOCTOR or COORDINATOR role with audit logging.
 * // SECURITY: Evolution text (clinical notes) is never returned without explicit
 *              authorization and audit log entry.
 */
@Component
public class ClinicalRecordFhirMapper implements FhirMapper<ClinicalRecordFhirMapper.ClinicalRecordDto, DocumentReference> {

    private static final Logger log = LoggerFactory.getLogger(ClinicalRecordFhirMapper.class);

    private static final String LOINC_SYSTEM = "http://loinc.org";
    private static final String LOINC_PROGRESS_NOTE = "11506-3";
    private static final String LOINC_PROGRESS_NOTE_DISPLAY = "Progress note";

    private static final String EXT_BASE = "http://bariatric.platform/fhir/StructureDefinition/";
    private static final String EXT_RECORD_VERSION = EXT_BASE + "clinical-record-version";
    private static final String EXT_DIGITAL_SIGNATURE = EXT_BASE + "digital-signature-hash";

    private static final String SYSTEM_BARIATRIC_RECORD = "urn:bariatric:clinical-record";

    /**
     * DTO for passing clinical record data to the mapper (avoids tight coupling to JPA entities).
     *
     * @param recordId             unique identifier for the clinical record
     * @param patientId            the patient this record belongs to
     * @param clinicalCenterId     the tenant
     * @param doctorId             the physician who created the record
     * @param versionNumber        event-sourced version number
     * @param digitalSignatureHash SHA-256 signature hash
     * @param createdAt            when the record was created
     * @param includeContent       if true, the content attachment is populated (requires auth)
     * @param encryptedContent     the encrypted evolution text (only used when includeContent=true)
     */
    public record ClinicalRecordDto(
            UUID recordId,
            UUID patientId,
            UUID clinicalCenterId,
            UUID doctorId,
            int versionNumber,
            String digitalSignatureHash,
            java.time.Instant createdAt,
            boolean includeContent,
            String encryptedContent
    ) {}

    /**
     * Maps a clinical record DTO to a FHIR R4 DocumentReference resource.
     *
     * @param domain the clinical record DTO
     * @return a FHIR R4 DocumentReference
     */
    @Override
    public DocumentReference toFhir(ClinicalRecordDto domain) {
        if (domain == null) {
            throw new FhirMappingException("Cannot map null ClinicalRecord to FHIR DocumentReference");
        }

        DocumentReference docRef = new DocumentReference();

        // Metadata
        Meta meta = new Meta();
        meta.setLastUpdated(Date.from(domain.createdAt()));
        meta.addProfile("http://bariatric.platform/fhir/StructureDefinition/BariatricClinicalRecord");
        docRef.setMeta(meta);

        docRef.setId(domain.recordId().toString());

        // Identifier
        Identifier identifier = new Identifier();
        identifier.setSystem(SYSTEM_BARIATRIC_RECORD);
        identifier.setValue(domain.recordId().toString());
        docRef.addIdentifier(identifier);

        // Status — always "current" for the latest version
        docRef.setStatus(Enumerations.DocumentReferenceStatus.CURRENT);
        docRef.setDocStatus(DocumentReference.ReferredDocumentStatus.FINAL);

        // Type: LOINC progress note
        CodeableConcept type = new CodeableConcept();
        type.addCoding(new Coding()
                .setSystem(LOINC_SYSTEM)
                .setCode(LOINC_PROGRESS_NOTE)
                .setDisplay(LOINC_PROGRESS_NOTE_DISPLAY));
        docRef.setType(type);

        // Subject: reference to the Patient resource
        docRef.setSubject(new Reference("Patient/" + domain.patientId().toString()));

        // Author: the physician
        docRef.addAuthor(new Reference("Practitioner/" + domain.doctorId().toString()));

        // Date
        docRef.setDate(Date.from(domain.createdAt()));

        // Extension: version number
        Extension versionExtension = new Extension();
        versionExtension.setUrl(EXT_RECORD_VERSION);
        versionExtension.setValue(new org.hl7.fhir.r4.model.IntegerType(domain.versionNumber()));
        docRef.addExtension(versionExtension);

        // Extension: digital signature hash
        if (domain.digitalSignatureHash() != null) {
            Extension sigExtension = new Extension();
            sigExtension.setUrl(EXT_DIGITAL_SIGNATURE);
            sigExtension.setValue(new StringType(domain.digitalSignatureHash()));
            docRef.addExtension(sigExtension);
        }

        // Content attachment (only when explicitly requested and authorized)
        DocumentReference.DocumentReferenceContentComponent content =
                new DocumentReference.DocumentReferenceContentComponent();
        Attachment attachment = new Attachment();
        attachment.setContentType("text/plain; charset=UTF-8");

        if (domain.includeContent() && domain.encryptedContent() != null) {
            // SECURITY: Content is included only when caller has authorization
            //           The caller is responsible for decrypting before passing here,
            //           OR passing the encrypted blob for downstream decryption
            attachment.setTitle("Clinical Evolution Note v" + domain.versionNumber());
            attachment.setData(domain.encryptedContent().getBytes());
        } else {
            attachment.setTitle("Clinical Evolution Note v" + domain.versionNumber() + " [content omitted]");
        }

        content.setAttachment(attachment);
        docRef.addContent(content);

        // Context: clinical center
        DocumentReference.DocumentReferenceContextComponent context =
                new DocumentReference.DocumentReferenceContextComponent();
        context.addRelated(new Reference("Organization/" + domain.clinicalCenterId().toString()));
        docRef.setContext(context);

        log.debug("ClinicalRecord FHIR DocumentReference created: recordId={} version={}",
                domain.recordId(), domain.versionNumber());

        return docRef;
    }

    @Override
    public ClinicalRecordDto toDomain(DocumentReference fhirResource) {
        throw new UnsupportedOperationException(
                "Inbound FHIR DocumentReference mapping to ClinicalRecord is not supported. " +
                "Clinical records are created exclusively through the platform's use cases.");
    }
}
