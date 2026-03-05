package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.AppointmentResponse;
import com.bariatric.platform.application.usecase.GetAppointmentsUseCase;
import com.bariatric.platform.domain.model.appointment.Appointment;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.AppointmentRepository;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Interactor for retrieving clinical appointments for a patient.
 *
 * // SECURITY: All queries are tenant-scoped
 */
@Service
@Transactional(readOnly = true)
public class GetAppointmentsInteractor implements GetAppointmentsUseCase {

    private final AppointmentRepository appointmentRepository;

    public GetAppointmentsInteractor(AppointmentRepository appointmentRepository) {
        this.appointmentRepository = appointmentRepository;
    }

    @Override
    public List<AppointmentResponse> getForPatient(PatientId patientId, TenantId clinicalCenterId,
                                                    Optional<String> type,
                                                    Optional<Instant> from, Optional<Instant> to) {
        List<Appointment> appointments;

        if (from.isPresent() || to.isPresent()) {
            // Provide non-null defaults: JPQL cannot handle nullable Instant params (PG 42P18)
            Instant effectiveFrom = from.orElse(Instant.EPOCH);
            Instant effectiveTo   = to.orElse(Instant.now().plus(Duration.ofDays(3650)));
            appointments = appointmentRepository.findByPatientIdAndTimeRange(
                    patientId, clinicalCenterId,
                    effectiveFrom,
                    effectiveTo
            );
        } else {
            appointments = appointmentRepository.findByPatientId(patientId, clinicalCenterId);
        }

        // Apply optional type filter in-memory (small result sets per patient)
        return appointments.stream()
                .filter(a -> type.isEmpty() || a.appointmentType().name().equalsIgnoreCase(type.get()))
                .map(this::toResponse)
                .toList();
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
