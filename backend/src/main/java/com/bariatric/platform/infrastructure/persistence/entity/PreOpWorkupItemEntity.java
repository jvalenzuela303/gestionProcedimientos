package com.bariatric.platform.infrastructure.persistence.entity;

import com.bariatric.platform.domain.model.preop.PreOpWorkupStatus;
import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.EnumType;
import jakarta.persistence.Enumerated;
import jakarta.persistence.Id;
import jakarta.persistence.Table;

import java.time.Instant;
import java.util.UUID;

/**
 * JPA entity for pre-operative workup checklist items.
 *
 * // COMPLIANCE: HIPAA — tenant-scoped via clinical_center_id; RLS enforced in DB
 */
@Entity
@Table(name = "pre_op_checklist_items")
public class PreOpWorkupItemEntity {

    @Id
    @Column(name = "id", updatable = false, nullable = false)
    private UUID id;

    @Column(name = "patient_id", nullable = false)
    private UUID patientId;

    @Column(name = "clinical_center_id", nullable = false)
    private UUID clinicalCenterId;

    @Column(name = "item_name", nullable = false, length = 200)
    private String itemName;

    @Column(name = "category", nullable = false, length = 50)
    private String category;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false, length = 30)
    private PreOpWorkupStatus status;

    @Column(name = "completed_by_id")
    private UUID completedById;

    @Column(name = "completed_at")
    private Instant completedAt;

    @Column(name = "notes", columnDefinition = "TEXT")
    private String notes;

    @Column(name = "sort_order", nullable = false)
    private int sortOrder;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "updated_at")
    private Instant updatedAt;

    public PreOpWorkupItemEntity() {}

    public UUID getId() { return id; }
    public void setId(UUID id) { this.id = id; }

    public UUID getPatientId() { return patientId; }
    public void setPatientId(UUID patientId) { this.patientId = patientId; }

    public UUID getClinicalCenterId() { return clinicalCenterId; }
    public void setClinicalCenterId(UUID clinicalCenterId) { this.clinicalCenterId = clinicalCenterId; }

    public String getItemName() { return itemName; }
    public void setItemName(String itemName) { this.itemName = itemName; }

    public String getCategory() { return category; }
    public void setCategory(String category) { this.category = category; }

    public PreOpWorkupStatus getStatus() { return status; }
    public void setStatus(PreOpWorkupStatus status) { this.status = status; }

    public UUID getCompletedById() { return completedById; }
    public void setCompletedById(UUID completedById) { this.completedById = completedById; }

    public Instant getCompletedAt() { return completedAt; }
    public void setCompletedAt(Instant completedAt) { this.completedAt = completedAt; }

    public String getNotes() { return notes; }
    public void setNotes(String notes) { this.notes = notes; }

    public int getSortOrder() { return sortOrder; }
    public void setSortOrder(int sortOrder) { this.sortOrder = sortOrder; }

    public Instant getCreatedAt() { return createdAt; }
    public void setCreatedAt(Instant createdAt) { this.createdAt = createdAt; }

    public Instant getUpdatedAt() { return updatedAt; }
    public void setUpdatedAt(Instant updatedAt) { this.updatedAt = updatedAt; }
}
