package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.model.shared.DoctorId;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.model.surgery.Surgery;
import com.bariatric.platform.domain.model.surgery.SurgeryId;
import com.bariatric.platform.domain.port.out.SurgeryRepository;
import com.bariatric.platform.infrastructure.persistence.entity.SurgeryEntity;
import com.bariatric.platform.infrastructure.persistence.repo.SurgeryJpaRepository;
import org.springframework.stereotype.Component;

import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.List;
import java.util.Optional;

/**
 * Adapter implementing the domain SurgeryRepository port using Spring Data JPA.
 *
 * // SECURITY: All queries include clinicalCenterId — tenant isolation enforced
 */
@Component
public class SurgeryRepositoryAdapter implements SurgeryRepository {

    private final SurgeryJpaRepository jpaRepository;

    public SurgeryRepositoryAdapter(SurgeryJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public Surgery save(Surgery surgery) {
        SurgeryEntity entity = toEntity(surgery);
        SurgeryEntity saved = jpaRepository.save(entity);
        return toDomain(saved);
    }

    @Override
    public Optional<Surgery> findById(SurgeryId surgeryId, TenantId clinicalCenterId) {
        return jpaRepository
                .findByIdAndClinicalCenterId(surgeryId.value(), clinicalCenterId.value())
                .map(this::toDomain);
    }

    @Override
    public List<Surgery> findByPatientId(PatientId patientId, TenantId clinicalCenterId) {
        return jpaRepository
                .findByPatientIdAndClinicalCenterId(patientId.value(), clinicalCenterId.value())
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public List<Surgery> findByDate(TenantId clinicalCenterId, LocalDate date) {
        Instant dayStart = date.atStartOfDay(ZoneOffset.UTC).toInstant();
        Instant dayEnd = date.plusDays(1).atStartOfDay(ZoneOffset.UTC).toInstant();
        return jpaRepository
                .findByClinicalCenterIdAndScheduledAtBetween(clinicalCenterId.value(), dayStart, dayEnd)
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public int countCapacitySlotsUsed(TenantId clinicalCenterId, LocalDate date) {
        Instant dayStart = date.atStartOfDay(ZoneOffset.UTC).toInstant();
        Instant dayEnd = date.plusDays(1).atStartOfDay(ZoneOffset.UTC).toInstant();
        return jpaRepository.sumCapacitySlotsByDate(clinicalCenterId.value(), dayStart, dayEnd);
    }

    @Override
    public List<Surgery> findAllByTenant(TenantId clinicalCenterId, int offset, int limit) {
        // Simple implementation using findAll with filtering — can be optimized with pageable
        return jpaRepository.findAll().stream()
                .filter(e -> clinicalCenterId.value().equals(e.getClinicalCenterId()))
                .skip(offset)
                .limit(limit)
                .map(this::toDomain)
                .toList();
    }

    @Override
    public List<Surgery> findByDateRangeAndCenter(LocalDate from, LocalDate to, TenantId clinicalCenterId) {
        return jpaRepository
                .findByDateRangeAndCenter(clinicalCenterId.value().toString(), from, to)
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public List<Surgery> findByDateAndCenter(LocalDate date, TenantId clinicalCenterId) {
        return jpaRepository
                .findByDateAndCenter(clinicalCenterId.value().toString(), date)
                .stream()
                .map(this::toDomain)
                .toList();
    }

    private SurgeryEntity toEntity(Surgery surgery) {
        SurgeryEntity entity = new SurgeryEntity();
        entity.setId(surgery.id().value());
        entity.setPatientId(surgery.patientId().value());
        entity.setClinicalCenterId(surgery.clinicalCenterId().value());
        entity.setSurgeonId(surgery.surgeonId().value());
        entity.setScheduledAt(surgery.scheduledAt());
        entity.setSurgeryType(surgery.surgeryType());
        entity.setStatus(surgery.status());
        entity.setOperatingRoomId(surgery.operatingRoomId());
        entity.setCapacitySlot(surgery.capacitySlot());
        entity.setCreatedAt(surgery.createdAt());
        entity.setCreatedBy(surgery.createdBy());
        return entity;
    }

    private Surgery toDomain(SurgeryEntity entity) {
        return new Surgery(
                SurgeryId.of(entity.getId()),
                PatientId.of(entity.getPatientId()),
                TenantId.of(entity.getClinicalCenterId()),
                DoctorId.of(entity.getSurgeonId()),
                entity.getScheduledAt(),
                entity.getSurgeryType(),
                entity.getStatus(),
                entity.getOperatingRoomId(),
                entity.getCapacitySlot(),
                entity.getCreatedAt(),
                entity.getCreatedBy()
        );
    }
}
