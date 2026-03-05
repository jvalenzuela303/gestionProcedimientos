package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.request.ScheduleSurgeryRequest;
import com.bariatric.platform.application.dto.response.SurgeryResponse;
import com.bariatric.platform.application.usecase.ScheduleSurgeryUseCase;
import com.bariatric.platform.domain.event.SurgeryScheduledEvent;
import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.exception.InvalidLifecycleTransitionException;
import com.bariatric.platform.domain.exception.SurgeryCapacityExceededException;
import com.bariatric.platform.domain.model.patient.Patient;
import com.bariatric.platform.domain.model.patient.PatientLifecycleStage;
import com.bariatric.platform.domain.model.shared.DoctorId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.model.surgery.Surgery;
import com.bariatric.platform.domain.port.out.AuditLogPort;
import com.bariatric.platform.domain.port.out.ClinicalCenterConfigPort;
import com.bariatric.platform.domain.port.out.PatientRepository;
import com.bariatric.platform.domain.port.out.SurgeryRepository;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneId;
import java.util.UUID;

/**
 * Use case interactor for scheduling bariatric surgeries.
 *
 * <p>Orchestrates:
 * <ol>
 *   <li>Verify patient exists in this tenant</li>
 *   <li>Verify patient lifecycle stage allows surgery scheduling</li>
 *   <li>Check and enforce daily surgery capacity limit</li>
 *   <li>Create the Surgery domain aggregate</li>
 *   <li>Update patient lifecycle stage to SURGERY_SCHEDULED</li>
 *   <li>Persist surgery and updated patient in a single transaction</li>
 *   <li>Audit log and metrics</li>
 * </ol>
 *
 * // COMPLIANCE: HIPAA - Surgery creation is audited; no PHI in logs
 */
@Service
public class ScheduleSurgeryInteractor implements ScheduleSurgeryUseCase {

    private static final Logger log = LoggerFactory.getLogger(ScheduleSurgeryInteractor.class);

    private final SurgeryRepository surgeryRepository;
    private final PatientRepository patientRepository;
    private final ClinicalCenterConfigPort configPort;
    private final AuditLogPort auditLogPort;
    private final ApplicationEventPublisher eventPublisher;
    private final JdbcTemplate jdbcTemplate;
    private final Counter surgeriesScheduledCounter;
    private final Counter capacityExceededCounter;

    public ScheduleSurgeryInteractor(SurgeryRepository surgeryRepository,
                                      PatientRepository patientRepository,
                                      ClinicalCenterConfigPort configPort,
                                      AuditLogPort auditLogPort,
                                      ApplicationEventPublisher eventPublisher,
                                      JdbcTemplate jdbcTemplate,
                                      MeterRegistry meterRegistry) {
        this.surgeryRepository = surgeryRepository;
        this.patientRepository = patientRepository;
        this.configPort = configPort;
        this.auditLogPort = auditLogPort;
        this.eventPublisher = eventPublisher;
        this.jdbcTemplate = jdbcTemplate;
        this.surgeriesScheduledCounter = Counter.builder("bariatric.surgeries.scheduled")
                .description("Number of surgeries scheduled")
                .register(meterRegistry);
        this.capacityExceededCounter = Counter.builder("bariatric.capacity.exceeded")
                .description("Number of times surgery capacity was exceeded")
                .register(meterRegistry);
    }

    @Override
    @Transactional
    public SurgeryResponse schedule(ScheduleSurgeryRequest request) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        UUID authenticatedUserId = extractAuthenticatedUserId();

        PatientId patientId = PatientId.of(request.patientId());
        DoctorId surgeonId = DoctorId.of(request.surgeonId());

        // Verify patient exists in this tenant
        Patient patient = patientRepository.findById(patientId, tenantId)
                .orElseThrow(() -> new EntityNotFoundException("Patient", patientId.toString()));

        // Verify lifecycle allows surgery scheduling
        validatePatientLifecycle(patient);

        // Get the local date of the scheduled surgery for capacity check
        String timeZone = configPort.getTimeZone(tenantId);
        LocalDate surgeryDate = request.scheduledAt()
                .atZone(ZoneId.of(timeZone))
                .toLocalDate();

        // Check capacity — this must be done transactionally to prevent race conditions
        int maxCapacity = configPort.getMaxDailySurgeries(tenantId);
        int currentUsed = surgeryRepository.countCapacitySlotsUsed(tenantId, surgeryDate);
        int newSlots = request.surgeryType() == com.bariatric.platform.domain.model.surgery.SurgeryType.REVISION ? 2 : 1;

        if (currentUsed + newSlots > maxCapacity) {
            capacityExceededCounter.increment();
            throw new SurgeryCapacityExceededException(
                    tenantId.toString(), surgeryDate, currentUsed, maxCapacity);
        }

        // Create the Surgery aggregate
        Surgery surgery = Surgery.schedule(
                patientId, tenantId, surgeonId,
                request.scheduledAt(), request.surgeryType(),
                request.operatingRoomId(), authenticatedUserId
        );

        // Persist the surgery
        Surgery savedSurgery = surgeryRepository.save(surgery);

        // Advance patient lifecycle to SURGERY_SCHEDULED if not already there
        if (patient.lifecycleStage() == PatientLifecycleStage.PRE_OP_WORKUP) {
            Patient updatedPatient = patient.withLifecycleStage(PatientLifecycleStage.SURGERY_SCHEDULED);
            patientRepository.save(updatedPatient);
        }

        // Publish domain event for async notification delivery
        // Look up the patient's linked user_id (may be null if patient has not self-registered)
        UUID patientUserId = resolvePatientUserId(patientId);
        eventPublisher.publishEvent(new SurgeryScheduledEvent(
                savedSurgery.id().value(),
                patientUserId != null ? patientUserId : patientId.value(), // fallback: patient synthetic ID
                request.surgeonId(), // surgeons ARE users — their user_id IS their doctorId
                tenantId,
                savedSurgery.scheduledAt(),
                request.surgeryType().name()
        ));

        // Audit log
        auditLogPort.log(
                authenticatedUserId, tenantId.value(),
                "SCHEDULE_SURGERY", "Surgery",
                savedSurgery.id().toString(),
                org.slf4j.MDC.get("ipHash"),
                Instant.now()
        );

        surgeriesScheduledCounter.increment();
        log.info("Surgery scheduled: surgeryId={}, patientId={}, type={}, date={}",
                savedSurgery.id(), patientId, request.surgeryType(), surgeryDate);

        return toResponse(savedSurgery);
    }

    /**
     * Looks up the user_id linked to a patient record.
     *
     * <p>The Patient domain aggregate intentionally does not carry the user_id field
     * (it belongs to infrastructure). A JDBC query is used here to avoid loading the full
     * PatientEntity just for this identifier. Returns null if no user account is linked.
     *
     * @param patientId the patient's synthetic identifier
     * @return the linked user UUID, or null if the patient has no linked user account
     */
    private UUID resolvePatientUserId(PatientId patientId) {
        try {
            return jdbcTemplate.queryForObject(
                    "SELECT user_id FROM patients WHERE id = ?::uuid",
                    UUID.class,
                    patientId.value().toString()
            );
        } catch (Exception e) {
            log.debug("Could not resolve user_id for patientId={}: {}", patientId, e.getMessage());
            return null;
        }
    }

    /**
     * Validates that the patient's current lifecycle stage permits surgery scheduling.
     * Must be in PRE_OP_WORKUP or already SURGERY_SCHEDULED (re-schedule scenario).
     *
     * @param patient the patient to validate
     * @throws InvalidLifecycleTransitionException if scheduling is not permitted
     */
    private void validatePatientLifecycle(Patient patient) {
        PatientLifecycleStage stage = patient.lifecycleStage();
        if (stage != PatientLifecycleStage.PRE_OP_WORKUP
                && stage != PatientLifecycleStage.SURGERY_SCHEDULED) {
            throw new InvalidLifecycleTransitionException(
                    "Patient",
                    patient.id().toString(),
                    stage.name(),
                    PatientLifecycleStage.SURGERY_SCHEDULED.name()
            );
        }
    }

    private SurgeryResponse toResponse(Surgery surgery) {
        return new SurgeryResponse(
                surgery.id().toString(),
                surgery.patientId().toString(),
                surgery.clinicalCenterId().toString(),
                surgery.surgeonId().toString(),
                surgery.scheduledAt(),
                surgery.surgeryType(),
                surgery.surgeryType().getClinicalName(),
                surgery.status(),
                surgery.operatingRoomId().toString(),
                surgery.capacitySlot(),
                surgery.createdAt()
        );
    }

    private UUID extractAuthenticatedUserId() {
        var auth = SecurityContextHolder.getContext().getAuthentication();
        if (auth == null || !auth.isAuthenticated()) {
            throw new IllegalStateException("No authenticated user in security context");
        }
        return UUID.fromString(auth.getName());
    }
}
