package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.request.ScheduleAppointmentRequest;
import com.bariatric.platform.application.dto.response.AppointmentResponse;
import com.bariatric.platform.application.usecase.ScheduleAppointmentUseCase;
import com.bariatric.platform.domain.event.AppointmentScheduledEvent;
import com.bariatric.platform.domain.model.appointment.Appointment;
import com.bariatric.platform.domain.model.shared.DoctorId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.AppointmentRepository;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import io.micrometer.core.instrument.Counter;
import io.micrometer.core.instrument.MeterRegistry;
import jakarta.annotation.PostConstruct;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.UUID;

/**
 * Interactor for scheduling clinical appointments (consultations, follow-ups).
 *
 * // COMPLIANCE: HIPAA - No PHI in AppointmentResponse
 */
@Service
@Transactional
public class ScheduleAppointmentInteractor implements ScheduleAppointmentUseCase {

    private final AppointmentRepository appointmentRepository;
    private final MeterRegistry meterRegistry;
    private final ApplicationEventPublisher eventPublisher;
    private final JdbcTemplate jdbcTemplate;
    private Counter appointmentsScheduledCounter;

    public ScheduleAppointmentInteractor(AppointmentRepository appointmentRepository,
                                          MeterRegistry meterRegistry,
                                          ApplicationEventPublisher eventPublisher,
                                          JdbcTemplate jdbcTemplate) {
        this.appointmentRepository = appointmentRepository;
        this.meterRegistry = meterRegistry;
        this.eventPublisher = eventPublisher;
        this.jdbcTemplate = jdbcTemplate;
    }

    @PostConstruct
    void initMetrics() {
        appointmentsScheduledCounter = Counter.builder("appointments.scheduled.total")
                .description("Total clinical appointments scheduled")
                .register(meterRegistry);
    }

    @Override
    public AppointmentResponse schedule(ScheduleAppointmentRequest request) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        UUID userId = UUID.fromString(
                SecurityContextHolder.getContext().getAuthentication().getName());

        PatientId patientId = PatientId.of(UUID.fromString(request.patientId()));
        DoctorId doctorId = DoctorId.of(UUID.fromString(request.doctorId()));

        Appointment appointment = Appointment.schedule(
                patientId,
                tenantId,
                doctorId,
                request.scheduledAt(),
                request.type(),
                request.notes(),
                userId
        );

        Appointment saved = appointmentRepository.save(appointment);
        appointmentsScheduledCounter.increment();

        // Publish domain event for async notification delivery
        UUID patientUserId = resolvePatientUserId(patientId.value());
        eventPublisher.publishEvent(new AppointmentScheduledEvent(
                saved.id().value(),
                patientUserId != null ? patientUserId : patientId.value(), // fallback: patient synthetic ID
                doctorId.value(), // doctors ARE users — their user_id IS their doctorId
                tenantId,
                saved.startTime(),
                saved.appointmentType().name()
        ));

        return toResponse(saved);
    }

    /**
     * Looks up the user_id linked to a patient record for notification routing.
     * Returns null if no user account is linked yet.
     *
     * @param patientUuid the patient's synthetic UUID
     * @return the linked user UUID, or null
     */
    private UUID resolvePatientUserId(UUID patientUuid) {
        try {
            return jdbcTemplate.queryForObject(
                    "SELECT user_id FROM patients WHERE id = ?::uuid",
                    UUID.class,
                    patientUuid.toString()
            );
        } catch (Exception e) {
            return null;
        }
    }

    private AppointmentResponse toResponse(Appointment a) {
        return new AppointmentResponse(
                a.id().value().toString(),
                a.patientId().value().toString(),
                a.clinicalCenterId().value().toString(),
                a.doctorId().value().toString(),
                a.appointmentType(),
                a.appointmentType().getClinicalDisplayName(),
                a.startTime(),
                a.endTime(),
                a.status(),
                a.notes(),
                a.createdAt()
        );
    }
}
