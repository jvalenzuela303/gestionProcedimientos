package com.bariatric.platform.infrastructure.persistence.adapter;

import com.bariatric.platform.domain.model.preop.PreOpWorkupItem;
import com.bariatric.platform.domain.port.out.PreOpWorkupItemRepository;
import com.bariatric.platform.infrastructure.persistence.entity.PreOpWorkupItemEntity;
import com.bariatric.platform.infrastructure.persistence.repo.PreOpWorkupItemJpaRepository;
import org.springframework.stereotype.Component;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

/**
 * Adapter bridging the domain {@link PreOpWorkupItemRepository} port to Spring Data JPA.
 *
 * // SECURITY: All queries include clinicalCenterId — tenant isolation enforced
 */
@Component
public class PreOpWorkupItemPersistenceAdapter implements PreOpWorkupItemRepository {

    private final PreOpWorkupItemJpaRepository jpaRepository;

    public PreOpWorkupItemPersistenceAdapter(PreOpWorkupItemJpaRepository jpaRepository) {
        this.jpaRepository = jpaRepository;
    }

    @Override
    public List<PreOpWorkupItem> findByPatient(UUID patientId, UUID clinicalCenterId) {
        return jpaRepository
                .findByPatientIdAndClinicalCenterIdOrderBySortOrderAsc(patientId, clinicalCenterId)
                .stream()
                .map(this::toDomain)
                .toList();
    }

    @Override
    public Optional<PreOpWorkupItem> findByIdAndTenant(UUID itemId, UUID clinicalCenterId) {
        return jpaRepository
                .findByIdAndClinicalCenterId(itemId, clinicalCenterId)
                .map(this::toDomain);
    }

    @Override
    public PreOpWorkupItem save(PreOpWorkupItem item) {
        PreOpWorkupItemEntity entity = toEntity(item);
        PreOpWorkupItemEntity saved = jpaRepository.save(entity);
        return toDomain(saved);
    }

    @Override
    public List<PreOpWorkupItem> saveAll(List<PreOpWorkupItem> items) {
        List<PreOpWorkupItemEntity> entities = items.stream()
                .map(this::toEntity)
                .toList();
        return jpaRepository.saveAll(entities).stream()
                .map(this::toDomain)
                .toList();
    }

    // -------------------------------------------------------------------------
    // Mapping helpers
    // -------------------------------------------------------------------------

    private PreOpWorkupItemEntity toEntity(PreOpWorkupItem item) {
        PreOpWorkupItemEntity e = new PreOpWorkupItemEntity();
        e.setId(item.id());
        e.setPatientId(item.patientId());
        e.setClinicalCenterId(item.clinicalCenterId());
        e.setItemName(item.itemName());
        e.setCategory(item.category());
        e.setStatus(item.status());
        e.setCompletedById(item.completedById());
        e.setCompletedAt(item.completedAt());
        e.setNotes(item.notes());
        e.setSortOrder(item.sortOrder());
        e.setCreatedAt(item.createdAt());
        return e;
    }

    private PreOpWorkupItem toDomain(PreOpWorkupItemEntity e) {
        return new PreOpWorkupItem(
                e.getId(),
                e.getPatientId(),
                e.getClinicalCenterId(),
                e.getItemName(),
                e.getCategory(),
                e.getStatus(),
                e.getCompletedById(),
                e.getCompletedAt(),
                e.getNotes(),
                e.getSortOrder(),
                e.getCreatedAt()
        );
    }
}
