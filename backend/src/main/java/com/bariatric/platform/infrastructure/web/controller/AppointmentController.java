package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.request.ScheduleAppointmentRequest;
import com.bariatric.platform.application.dto.response.AppointmentResponse;
import com.bariatric.platform.application.usecase.GetAppointmentsUseCase;
import com.bariatric.platform.application.usecase.ScheduleAppointmentUseCase;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.time.Instant;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * REST controller for appointment scheduling and retrieval.
 *
 * // SECURITY: All endpoints are tenant-scoped via JWT
 * // COMPLIANCE: HIPAA — AppointmentResponse contains no PHI
 */
@RestController
@RequestMapping("/api/v1/appointments")
public class AppointmentController {

    private final ScheduleAppointmentUseCase scheduleAppointmentUseCase;
    private final GetAppointmentsUseCase getAppointmentsUseCase;

    public AppointmentController(ScheduleAppointmentUseCase scheduleAppointmentUseCase,
                                  GetAppointmentsUseCase getAppointmentsUseCase) {
        this.scheduleAppointmentUseCase = scheduleAppointmentUseCase;
        this.getAppointmentsUseCase = getAppointmentsUseCase;
    }

    /**
     * Schedules a new clinical appointment.
     * POST /api/v1/appointments
     * Required role: DOCTOR, NURSE, ADMIN
     */
    @PostMapping
    @PreAuthorize("hasAnyRole('DOCTOR', 'NURSE', 'ADMIN')")
    public ResponseEntity<AppointmentResponse> createAppointment(
            @Valid @RequestBody ScheduleAppointmentRequest request) {
        AppointmentResponse response = scheduleAppointmentUseCase.schedule(request);
        return ResponseEntity.status(HttpStatus.CREATED).body(response);
    }

    /**
     * Retrieves appointments for a patient, with optional type and date filters.
     * GET /api/v1/appointments?patientId=&type=&from=&to=
     * Required role: DOCTOR, NURSE, ADMIN, PATIENT
     */
    @GetMapping
    @PreAuthorize("hasAnyRole('DOCTOR', 'NURSE', 'ADMIN', 'PATIENT')")
    public ResponseEntity<List<AppointmentResponse>> getAppointments(
            @RequestParam UUID patientId,
            @RequestParam(required = false) String type,
            @RequestParam(required = false) Instant from,
            @RequestParam(required = false) Instant to) {
        TenantId tenantId = TenantContextHolder.requireCurrentTenant();
        List<AppointmentResponse> appointments = getAppointmentsUseCase.getForPatient(
                PatientId.of(patientId),
                tenantId,
                Optional.ofNullable(type),
                Optional.ofNullable(from),
                Optional.ofNullable(to)
        );
        return ResponseEntity.ok(appointments);
    }
}
