package com.bariatric.platform.infrastructure.persistence.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

/**
 * JPA entity for nutritional adherence log persistence.
 *
 * <p>Records daily meal adherence data for post-operative bariatric patients.
 * No PHI — linked to patients only via synthetic UUID.
 *
 * // COMPLIANCE: HIPAA — No PHI fields; patient linked via synthetic patientId only
 */
@Entity
@Table(name = "nutrition_logs")
public class NutritionLogEntity {

    @Id
    @Column(name = "id", updatable = false, nullable = false)
    private UUID id;

    @Column(name = "patient_id", nullable = false)
    private UUID patientId;

    @Column(name = "clinical_center_id", nullable = false)
    private UUID clinicalCenterId;

    @Column(name = "log_date", nullable = false)
    private LocalDate logDate;

    @Column(name = "adherence_percent", nullable = false)
    private int adherencePercent;

    @Column(name = "meals_logged", nullable = false)
    private int mealsLogged;

    @Column(name = "target_meals", nullable = false)
    private int targetMeals;

    @Column(name = "observations", columnDefinition = "TEXT")
    private String observations;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    public NutritionLogEntity() {}

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public UUID getPatientId() { return patientId; }
    public void setPatientId(UUID patientId) { this.patientId = patientId; }

    public UUID getClinicalCenterId() { return clinicalCenterId; }
    public void setClinicalCenterId(UUID clinicalCenterId) { this.clinicalCenterId = clinicalCenterId; }

    public LocalDate getLogDate() { return logDate; }
    public void setLogDate(LocalDate logDate) { this.logDate = logDate; }

    public int getAdherencePercent() { return adherencePercent; }
    public void setAdherencePercent(int adherencePercent) { this.adherencePercent = adherencePercent; }

    public int getMealsLogged() { return mealsLogged; }
    public void setMealsLogged(int mealsLogged) { this.mealsLogged = mealsLogged; }

    public int getTargetMeals() { return targetMeals; }
    public void setTargetMeals(int targetMeals) { this.targetMeals = targetMeals; }

    public String getObservations() { return observations; }
    public void setObservations(String observations) { this.observations = observations; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }
}
