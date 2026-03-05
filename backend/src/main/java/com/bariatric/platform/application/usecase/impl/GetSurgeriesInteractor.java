package com.bariatric.platform.application.usecase.impl;

import com.bariatric.platform.application.dto.response.SurgeryCalendarResponse;
import com.bariatric.platform.application.dto.response.SurgeryResponse;
import com.bariatric.platform.application.usecase.GetSurgeriesUseCase;
import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;
import com.bariatric.platform.domain.model.surgery.Surgery;
import com.bariatric.platform.domain.port.out.ClinicalCenterConfigPort;
import com.bariatric.platform.domain.port.out.SurgeryRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.LocalDate;
import java.util.List;
import java.util.stream.Collectors;

/**
 * Interactor that retrieves all surgeries for a given patient within a clinical center.
 *
 * // SECURITY: All queries are tenant-scoped — no cross-center data leakage
 */
@Service
@Transactional(readOnly = true)
public class GetSurgeriesInteractor implements GetSurgeriesUseCase {

    private final SurgeryRepository surgeryRepository;
    private final ClinicalCenterConfigPort configPort;

    public GetSurgeriesInteractor(SurgeryRepository surgeryRepository,
                                   ClinicalCenterConfigPort configPort) {
        this.surgeryRepository = surgeryRepository;
        this.configPort = configPort;
    }

    @Override
    public List<SurgeryResponse> getSurgeriesForPatient(PatientId patientId, TenantId clinicalCenterId) {
        return surgeryRepository.findByPatientId(patientId, clinicalCenterId)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Override
    public List<SurgeryResponse> getAllForTenant(TenantId clinicalCenterId, int offset, int limit) {
        return surgeryRepository.findAllByTenant(clinicalCenterId, offset, limit)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Override
    public List<SurgeryResponse> getByDateRange(LocalDate from, LocalDate to, TenantId clinicalCenterId) {
        return surgeryRepository.findByDateRangeAndCenter(from, to, clinicalCenterId)
                .stream()
                .map(this::toResponse)
                .toList();
    }

    @Override
    public SurgeryCalendarResponse getCalendar(LocalDate date, TenantId clinicalCenterId) {
        List<Surgery> surgeries = surgeryRepository.findByDateAndCenter(date, clinicalCenterId);
        int maxSlots = configPort.getMaxDailySurgeries(clinicalCenterId);
        int usedSlots = surgeryRepository.countCapacitySlotsUsed(clinicalCenterId, date);
        int available = Math.max(0, maxSlots - usedSlots);

        List<SurgeryResponse> surgeryResponses = surgeries.stream()
                .map(this::toResponse)
                .toList();

        return new SurgeryCalendarResponse(
                date.toString(),
                maxSlots,
                usedSlots,
                available,
                surgeryResponses
        );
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
                surgery.operatingRoomId() != null ? surgery.operatingRoomId().toString() : "",
                surgery.capacitySlot(),
                surgery.createdAt()
        );
    }
}
