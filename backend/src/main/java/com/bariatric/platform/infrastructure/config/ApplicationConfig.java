package com.bariatric.platform.infrastructure.config;

import com.bariatric.platform.application.mapper.PatientMapper;
import com.bariatric.platform.application.usecase.RegisterPatientUseCase;
import com.bariatric.platform.application.usecase.SelfRegisterPatientUseCase;
import com.bariatric.platform.application.usecase.impl.AssignDoctorToCenterInteractor;
import com.bariatric.platform.application.usecase.impl.CreateDoctorInteractor;
import com.bariatric.platform.application.usecase.impl.RegisterPatientInteractor;
import com.bariatric.platform.application.usecase.impl.SelfRegisterPatientInteractor;
import com.bariatric.platform.domain.port.out.AuditLogPort;
import com.bariatric.platform.domain.port.out.PatientRepository;
import com.bariatric.platform.domain.port.out.TokenizationPort;
import com.bariatric.platform.domain.service.CandidacyEvaluationService;
import com.bariatric.platform.infrastructure.persistence.adapter.ClinicalCenterConfigAdapter;
import com.bariatric.platform.domain.port.out.ClinicalCenterConfigPort;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.jdbc.core.JdbcTemplate;
import org.springframework.scheduling.annotation.EnableAsync;
import org.springframework.security.core.userdetails.UserDetailsService;
import com.bariatric.platform.infrastructure.persistence.repo.UserJpaRepository;
import org.springframework.security.core.authority.SimpleGrantedAuthority;
import org.springframework.security.core.userdetails.User;
import org.springframework.security.core.userdetails.UsernameNotFoundException;
import org.springframework.security.crypto.password.PasswordEncoder;

import java.util.stream.Collectors;

/**
 * Composition root — wires together domain services, use cases, and their adapters.
 *
 * <p>This configuration class is the only place where application-layer components
 * are instantiated with their infrastructure dependencies. This keeps the use-case
 * interactors free of Spring annotations and ensures the dependency graph is explicit.
 *
 * <p>No business logic belongs here — only constructor injection wiring.
 */
@Configuration
@EnableAsync
public class ApplicationConfig {

    /**
     * Domain service for IFSO 2022 candidacy evaluation.
     * No infrastructure dependencies — pure domain logic.
     */
    @Bean
    public CandidacyEvaluationService candidacyEvaluationService() {
        return new CandidacyEvaluationService();
    }

    /**
     * Patient mapper for domain → DTO conversions.
     */
    @Bean
    public PatientMapper patientMapper() {
        return new PatientMapper();
    }

    /**
     * Use case: patient registration.
     * Wired with its required output ports.
     */
    @Bean
    public RegisterPatientUseCase registerPatientUseCase(
            PatientRepository patientRepository,
            TokenizationPort tokenizationPort,
            AuditLogPort auditLogPort,
            PatientMapper patientMapper) {
        return new RegisterPatientInteractor(patientRepository, tokenizationPort, auditLogPort, patientMapper);
    }

    /**
     * Use case: patient self-registration (PATIENT role, mobile app).
     * Uses a simplified DTO with snake_case fields and auto-links the
     * authenticated user's JWT identity to the new patient record.
     */
    @Bean
    public SelfRegisterPatientUseCase selfRegisterPatientUseCase(
            PatientRepository patientRepository,
            TokenizationPort tokenizationPort,
            AuditLogPort auditLogPort,
            PatientMapper patientMapper) {
        return new SelfRegisterPatientInteractor(patientRepository, tokenizationPort, auditLogPort, patientMapper);
    }

    /**
     * Admin use case: create a doctor user account.
     * Wires BCrypt encoder for password hashing.
     */
    @Bean
    public CreateDoctorInteractor createDoctorInteractor(UserJpaRepository userJpaRepository,
                                                          PasswordEncoder passwordEncoder,
                                                          JdbcTemplate jdbcTemplate) {
        return new CreateDoctorInteractor(userJpaRepository, passwordEncoder, jdbcTemplate);
    }

    /**
     * Admin use case: assign or revoke a doctor's access to a clinical center.
     */
    @Bean
    public AssignDoctorToCenterInteractor assignDoctorToCenterInteractor(JdbcTemplate jdbcTemplate) {
        return new AssignDoctorToCenterInteractor(jdbcTemplate);
    }

    /**
     * UserDetailsService for Spring Security authentication.
     * Loads users from the database by username.
     *
     * // SECURITY: Returns empty user details for unknown users via UsernameNotFoundException
     *   which Spring Security maps to BadCredentialsException (no username enumeration)
     */
    @Bean
    public UserDetailsService userDetailsService(UserJpaRepository userJpaRepository) {
        return username -> {
            var userEntity = userJpaRepository.findByUsername(username)
                    .orElseThrow(() -> new UsernameNotFoundException("User not found"));
            var authorities = userEntity.getRoles().stream()
                    .map(role -> new SimpleGrantedAuthority("ROLE_" + role.name()))
                    .collect(Collectors.toList());
            return User.builder()
                    .username(userEntity.getUsername())
                    .password(userEntity.getPasswordHash())
                    .authorities(authorities)
                    .disabled(!userEntity.isActive())
                    .accountLocked(userEntity.isLocked())
                    .build();
        };
    }

}
