package com.bariatric.platform.infrastructure.web.advice;

import com.bariatric.platform.domain.exception.BmiCalculationException;
import com.bariatric.platform.domain.exception.EntityNotFoundException;
import com.bariatric.platform.domain.exception.InvalidLifecycleTransitionException;
import com.bariatric.platform.domain.exception.SurgeryCapacityExceededException;
import com.bariatric.platform.domain.exception.TenantAccessViolationException;
import com.bariatric.platform.infrastructure.persistence.adapter.TokenizationAdapter;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.HttpStatus;
import org.springframework.http.ProblemDetail;
import org.springframework.http.ResponseEntity;
import org.springframework.dao.DataIntegrityViolationException;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.validation.FieldError;
import org.springframework.web.bind.MethodArgumentNotValidException;
import org.springframework.web.bind.annotation.ExceptionHandler;
import org.springframework.web.bind.annotation.RestControllerAdvice;
import org.springframework.web.method.annotation.MethodArgumentTypeMismatchException;

import java.net.URI;
import java.time.Instant;
import java.util.Map;
import java.util.stream.Collectors;

/**
 * Global exception handler returning RFC 7807 Problem Details format.
 *
 * <p>All exception handlers:
 * <ul>
 *   <li>Return {@code application/problem+json} format</li>
 *   <li>Never expose stack traces, internal class names, or PHI</li>
 *   <li>Include a {@code timestamp} extension for client-side debugging</li>
 *   <li>Log at appropriate level (ERROR for system failures, WARN for business rules)</li>
 * </ul>
 *
 * // SECURITY: Stack traces are NEVER included in production responses
 * // COMPLIANCE: HIPAA - Error messages must not contain PHI or internal system details
 */
@RestControllerAdvice
public class GlobalExceptionHandler {

    private static final Logger log = LoggerFactory.getLogger(GlobalExceptionHandler.class);

    private static final String PROBLEM_BASE_URI = "https://bariatric-platform.com/problems/";

    /**
     * Handles EntityNotFoundException with 404 Not Found.
     */
    @ExceptionHandler(EntityNotFoundException.class)
    public ResponseEntity<ProblemDetail> handleEntityNotFound(EntityNotFoundException ex) {
        // SECURITY: Safe to log entity type and synthetic ID — no PHI
        log.warn("Entity not found: type={}, id={}", ex.getEntityType(), ex.getEntityId());
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.NOT_FOUND, ex.getMessage());
        problem.setType(URI.create(PROBLEM_BASE_URI + "entity-not-found"));
        problem.setTitle("Resource Not Found");
        problem.setProperty("timestamp", Instant.now().toString());
        problem.setProperty("entityType", ex.getEntityType());
        return ResponseEntity.status(HttpStatus.NOT_FOUND).body(problem);
    }

    /**
     * Handles BmiCalculationException with 422 Unprocessable Entity.
     * This indicates invalid anthropometric data.
     */
    @ExceptionHandler(BmiCalculationException.class)
    public ResponseEntity<ProblemDetail> handleBmiCalculation(BmiCalculationException ex) {
        log.warn("BMI calculation error: {}", ex.getMessage());
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.UNPROCESSABLE_ENTITY,
                "Invalid anthropometric data. Please verify weight and height values.");
        problem.setType(URI.create(PROBLEM_BASE_URI + "bmi-calculation-error"));
        problem.setTitle("BMI Calculation Error");
        problem.setProperty("timestamp", Instant.now().toString());
        // SECURITY: ex.getMessage() may contain input values — use generic message
        return ResponseEntity.status(HttpStatus.UNPROCESSABLE_ENTITY).body(problem);
    }

    /**
     * Handles SurgeryCapacityExceededException with 409 Conflict.
     */
    @ExceptionHandler(SurgeryCapacityExceededException.class)
    public ResponseEntity<ProblemDetail> handleSurgeryCapacity(SurgeryCapacityExceededException ex) {
        log.warn("Surgery capacity exceeded: center={}, date={}, count={}/{}",
                ex.getClinicalCenterId(), ex.getDate(), ex.getCurrentCount(), ex.getMaxCapacity());
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.CONFLICT,
                String.format("Surgery capacity for this date is full (%d/%d slots used). "
                        + "Please select a different date.", ex.getCurrentCount(), ex.getMaxCapacity()));
        problem.setType(URI.create(PROBLEM_BASE_URI + "surgery-capacity-exceeded"));
        problem.setTitle("Surgery Capacity Exceeded");
        problem.setProperty("timestamp", Instant.now().toString());
        problem.setProperty("date", ex.getDate().toString());
        problem.setProperty("currentCount", ex.getCurrentCount());
        problem.setProperty("maxCapacity", ex.getMaxCapacity());
        return ResponseEntity.status(HttpStatus.CONFLICT).body(problem);
    }

    /**
     * Handles TenantAccessViolationException with 403 Forbidden.
     * This is a security event — logged at WARN with security marker.
     */
    @ExceptionHandler(TenantAccessViolationException.class)
    public ResponseEntity<ProblemDetail> handleTenantViolation(TenantAccessViolationException ex) {
        // SECURITY: Log full context for security incident response
        log.warn("SECURITY: Tenant access violation — user={}, requestingTenant={}, targetTenant={}",
                ex.getRequestingUserId(), ex.getRequestingTenantId(), ex.getTargetTenantId());
        // SECURITY: Return a generic 403 — do not reveal tenant details to the attacker
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.FORBIDDEN,
                "Access denied to requested resource.");
        problem.setType(URI.create(PROBLEM_BASE_URI + "access-denied"));
        problem.setTitle("Access Denied");
        problem.setProperty("timestamp", Instant.now().toString());
        return ResponseEntity.status(HttpStatus.FORBIDDEN).body(problem);
    }

    /**
     * Handles InvalidLifecycleTransitionException with 409 Conflict.
     */
    @ExceptionHandler(InvalidLifecycleTransitionException.class)
    public ResponseEntity<ProblemDetail> handleLifecycleTransition(InvalidLifecycleTransitionException ex) {
        log.warn("Invalid lifecycle transition: entity={}, id={}, from={}, to={}",
                ex.getEntityType(), ex.getEntityId(), ex.getFromStage(), ex.getToStage());
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.CONFLICT,
                String.format("Cannot transition from %s to %s. "
                        + "The requested operation is not valid at the current lifecycle stage.",
                        ex.getFromStage(), ex.getToStage()));
        problem.setType(URI.create(PROBLEM_BASE_URI + "invalid-lifecycle-transition"));
        problem.setTitle("Invalid Lifecycle Transition");
        problem.setProperty("timestamp", Instant.now().toString());
        problem.setProperty("currentStage", ex.getFromStage());
        problem.setProperty("requestedStage", ex.getToStage());
        return ResponseEntity.status(HttpStatus.CONFLICT).body(problem);
    }

    /**
     * Handles TokenizationException with 503 Service Unavailable.
     */
    @ExceptionHandler(TokenizationAdapter.TokenizationException.class)
    public ResponseEntity<ProblemDetail> handleTokenization(TokenizationAdapter.TokenizationException ex) {
        // SECURITY: Log at ERROR — vault unavailability requires immediate attention
        log.error("Tokenization service error: {}", ex.getMessage());
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.SERVICE_UNAVAILABLE,
                "A security service is temporarily unavailable. Please retry in a moment.");
        problem.setType(URI.create(PROBLEM_BASE_URI + "tokenization-error"));
        problem.setTitle("Security Service Unavailable");
        problem.setProperty("timestamp", Instant.now().toString());
        return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(problem);
    }

    /**
     * Handles Jakarta validation failures with 400 Bad Request.
     * Returns a map of field name -> validation message.
     */
    @ExceptionHandler(MethodArgumentNotValidException.class)
    public ResponseEntity<ProblemDetail> handleValidation(MethodArgumentNotValidException ex) {
        Map<String, String> fieldErrors = ex.getBindingResult().getFieldErrors().stream()
                .collect(Collectors.toMap(
                        FieldError::getField,
                        fe -> fe.getDefaultMessage() != null ? fe.getDefaultMessage() : "Invalid value",
                        (existing, replacement) -> existing
                ));
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(HttpStatus.BAD_REQUEST,
                "Request validation failed. Please check the provided data.");
        problem.setType(URI.create(PROBLEM_BASE_URI + "validation-error"));
        problem.setTitle("Validation Error");
        problem.setProperty("timestamp", Instant.now().toString());
        // SECURITY: Field names are safe to expose; values from the request are NOT included
        problem.setProperty("errors", fieldErrors);
        return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(problem);
    }

    /**
     * Handles Spring Security AccessDeniedException with 403 Forbidden.
     * Without this handler the catch-all @ExceptionHandler(Exception.class) below
     * would return 500 for @PreAuthorize failures.
     *
     * // SECURITY: Returns generic message — no role or permission details exposed
     */
    @ExceptionHandler(AccessDeniedException.class)
    public ResponseEntity<ProblemDetail> handleAccessDenied(AccessDeniedException ex) {
        log.warn("Access denied: {}", ex.getMessage());
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.FORBIDDEN, "Insufficient permissions to perform this action.");
        problem.setType(URI.create(PROBLEM_BASE_URI + "forbidden"));
        problem.setTitle("Forbidden");
        problem.setProperty("timestamp", Instant.now().toString());
        return ResponseEntity.status(HttpStatus.FORBIDDEN).body(problem);
    }

    /**
     * Handles DB unique constraint violations with 409 Conflict.
     *
     * <p>Used primarily when a PATIENT tries to self-register a second time
     * (the {@code uq_patients_user_tenant} index prevents duplicate links between
     * a user account and a patient record within the same clinical center).
     */
    @ExceptionHandler(DataIntegrityViolationException.class)
    public ResponseEntity<ProblemDetail> handleDataIntegrityViolation(
            DataIntegrityViolationException ex) {
        log.warn("Data integrity violation: {}", ex.getMostSpecificCause().getMessage());
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.CONFLICT,
                "A patient record is already linked to this user account in this clinical center.");
        problem.setType(URI.create(PROBLEM_BASE_URI + "conflict"));
        problem.setTitle("Conflict");
        problem.setProperty("timestamp", Instant.now().toString());
        return ResponseEntity.status(HttpStatus.CONFLICT).body(problem);
    }

    /**
     * Handles path/query variable type conversion failures with 400 Bad Request.
     *
     * <p>Typical cause: a non-UUID string (e.g. "p1") passed where a {@code UUID}
     * path variable is expected. Logged at WARN without stacktrace — this is a
     * client-side input error, not a server fault.
     */
    @ExceptionHandler(MethodArgumentTypeMismatchException.class)
    public ResponseEntity<ProblemDetail> handleTypeMismatch(MethodArgumentTypeMismatchException ex) {
        // SECURITY: log parameter name only, never the received value (may contain PII)
        log.warn("Type mismatch on parameter '{}': expected {}",
                ex.getName(),
                ex.getRequiredType() != null ? ex.getRequiredType().getSimpleName() : "unknown");
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.BAD_REQUEST,
                "Invalid value for parameter '" + ex.getName() + "'. "
                + "Expected type: " + (ex.getRequiredType() != null
                        ? ex.getRequiredType().getSimpleName() : "unknown") + ".");
        problem.setType(URI.create(PROBLEM_BASE_URI + "invalid-parameter"));
        problem.setTitle("Invalid Parameter");
        problem.setProperty("timestamp", Instant.now().toString());
        problem.setProperty("parameter", ex.getName());
        return ResponseEntity.status(HttpStatus.BAD_REQUEST).body(problem);
    }

    /**
     * Catch-all handler for unexpected exceptions.
     * Returns 500 with a generic message — NEVER exposes stack trace or internal details.
     */
    @ExceptionHandler(Exception.class)
    public ResponseEntity<ProblemDetail> handleGenericException(Exception ex) {
        // SECURITY: Log full exception internally but return only generic message
        log.error("Unhandled exception: {}", ex.getMessage(), ex);
        ProblemDetail problem = ProblemDetail.forStatusAndDetail(
                HttpStatus.INTERNAL_SERVER_ERROR,
                "An unexpected error occurred. Please contact support if the issue persists.");
        problem.setType(URI.create(PROBLEM_BASE_URI + "internal-error"));
        problem.setTitle("Internal Server Error");
        problem.setProperty("timestamp", Instant.now().toString());
        return ResponseEntity.status(HttpStatus.INTERNAL_SERVER_ERROR).body(problem);
    }
}
