package com.bariatric.platform.infrastructure.web.controller;

import com.bariatric.platform.application.dto.response.DoctorSummaryResponse;
import com.bariatric.platform.infrastructure.persistence.repo.UserJpaRepository;
import com.bariatric.platform.infrastructure.security.TenantContextHolder;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

/**
 * REST controller exposing doctor-related read endpoints.
 */
@RestController
@RequestMapping("/api/v1/doctors")
public class DoctorController {

    private final UserJpaRepository userRepository;

    public DoctorController(UserJpaRepository userRepository) {
        this.userRepository = userRepository;
    }

    /**
     * Returns all active doctors in the current tenant (clinical center).
     * Used by the mobile app to populate the "assigned doctor" dropdown.
     *
     * @return list of DoctorSummaryResponse — id + email
     */
    @GetMapping
    @PreAuthorize("hasRole('DOCTOR') or hasRole('ADMIN') or hasRole('PATIENT')")
    public ResponseEntity<List<DoctorSummaryResponse>> listDoctors() {
        UUID tenantId = TenantContextHolder.requireCurrentTenant().value();
        List<Object[]> rows = userRepository.findActiveDoctorsByClinicalCenter(tenantId);
        List<DoctorSummaryResponse> doctors = rows.stream()
                .map(row -> new DoctorSummaryResponse(
                        row[0].toString(),
                        (String) row[1]
                ))
                .toList();
        return ResponseEntity.ok(doctors);
    }
}
