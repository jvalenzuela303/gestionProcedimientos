package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.model.appointment.Appointment;
import com.bariatric.platform.domain.model.appointment.AppointmentId;
import com.bariatric.platform.domain.model.appointment.AppointmentStatus;
import com.bariatric.platform.domain.model.appointment.AppointmentType;
import com.bariatric.platform.domain.model.shared.DoctorId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.port.out.AppointmentRepository;
import com.bariatric.platform.infrastructure.persistence.entity.AppointmentEntity;
import com.bariatric.platform.infrastructure.persistence.repo.AppointmentJpaRepository;
import org.springframework.stereotype.Component;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

/**
 * Adapter implementing the domain AppointmentRepository port using Spring Data JPA.
 *
 * // SECURITY: All queries include clinicalCenterId — tenant isolation enforced
 */
@Component
public class AppointmentRepositoryAdapter implements AppointmentRepository {

    private final AppointmentJpaRepository jpaRepository;

    public AppointmentRepositoryAdapter(AppointmentJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public Appointment save(Appointment appointment) {
        AppointmentEntity entity = toEntity(appointment);
        AppointmentEntity saved = jpaRepository.save(entity);
        return toDomain(saved);
    }

    @Override
    public Optional<Appointment> findById(AppointmentId appointmentId, TenantId clinicalCenterId) {
        return jpaRepository
                .findByIdAndClinicalCenterId(appointmentId.value(), clinicalCenterId.value())
                .map(this::toDomain);
    }

    @Override
    public List<Appointment> findByPatientId(PatientId patientId, TenantId clinicalCenterId) {
        return jpaRepository
                .findByPatientIdAndClinicalCenterIdOrderByStartTimeDesc(
                        patientId.value(), clinicalCenterId.value())
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public List<Appointment> findByPatientIdAndTimeRange(PatientId patientId, TenantId clinicalCenterId,
                                                          Instant from, Instant to) {
        return jpaRepository
                .findByPatientIdAndTimeRange(patientId.value(), clinicalCenterId.value(), from, to)
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public List<Appointment> findByDoctorAndTimeRange(DoctorId doctorId, TenantId clinicalCenterId,
                                                       Instant from, Instant to) {
        return jpaRepository
                .findByDoctorIdAndTimeRange(doctorId.value(), clinicalCenterId.value(), from, to)
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public boolean hasConflict(DoctorId doctorId, TenantId clinicalCenterId,
                                Instant startTime, Instant endTime) {
        return jpaRepository.hasConflict(doctorId.value(), clinicalCenterId.value(), startTime, endTime);
    }

    // ===== MAPPING =====

    private AppointmentEntity toEntity(Appointment a) {
        AppointmentEntity entity = new AppointmentEntity();
        entity.setId(a.id().value());
        entity.setPatientId(a.patientId().value());
        entity.setClinicalCenterId(a.clinicalCenterId().value());
        entity.setDoctorId(a.doctorId().value());
        entity.setAppointmentType(a.appointmentType().name());
        entity.setStartTime(a.startTime());
        entity.setEndTime(a.endTime());
        entity.setStatus(a.status().name());
        entity.setNotes(a.notes());
        entity.setCreatedAt(a.createdAt());
        entity.setCreatedBy(a.createdBy());
        entity.setUpdatedAt(Instant.now());
        return entity;
    }

    private Appointment toDomain(AppointmentEntity e) {
        return new Appointment(
                new AppointmentId(e.getId()),
                PatientId.of(e.getPatientId()),
                TenantId.of(e.getClinicalCenterId()),
                DoctorId.of(e.getDoctorId()),
                AppointmentType.valueOf(e.getAppointmentType()),
                e.getStartTime(),
                e.getEndTime(),
                AppointmentStatus.valueOf(e.getStatus()),
                e.getNotes(),
                e.getCreatedAt(),
                e.getCreatedBy()
        );
    }
}
