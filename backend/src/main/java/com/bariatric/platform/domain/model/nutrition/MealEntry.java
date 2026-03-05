package com.bariatric.platform.domain.model.nutrition;

import com.bariatric.platform.domain.model.shared.PatientId;
import com.bariatric.platform.domain.model.shared.TenantId;

import java.time.Instant;
import java.time.LocalDate;

/**
 * Domain record representing an individual meal or food item logged by a patient.
 *
 * <p>Post-operative bariatric patients are prescribed 5–6 small meals per day.
 * Each entry captures what was eaten and when, enabling nutritionists to audit
 * dietary compliance beyond the aggregate adherence percentage.
 *
 * <p>Valid meal types:
 * <ul>
 *   <li>BREAKFAST — morning meal</li>
 *   <li>MID_MORNING — mid-morning snack</li>
 *   <li>LUNCH — midday meal</li>
 *   <li>AFTERNOON — afternoon snack</li>
 *   <li>DINNER — evening meal</li>
 *   <li>SNACK — unplanned snack</li>
 * </ul>
 *
 * // COMPLIANCE: HIPAA — food names / quantities are clinical dietary data,
 *               linked to patient only via synthetic PatientId.
 */
public record MealEntry(

        MealEntryId id,
        PatientId patientId,
        TenantId clinicalCenterId,
        LocalDate logDate,

        /** Meal slot: BREAKFAST, MID_MORNING, LUNCH, AFTERNOON, DINNER, SNACK */
        String mealType,

        /** Name of the food/dish consumed. */
        String foodName,

        /** Optional portion description, e.g. "200g", "1 bowl". */
        String quantity,

        /** Optional clinical or patient note. */
        String notes,

        Instant loggedAt

) {

    public MealEntry {
        if (id == null) throw new IllegalArgumentException("MealEntryId must not be null");
        if (patientId == null) throw new IllegalArgumentException("PatientId must not be null");
        if (clinicalCenterId == null) throw new IllegalArgumentException("ClinicalCenterId must not be null");
        if (logDate == null) throw new IllegalArgumentException("LogDate must not be null");
        if (mealType == null || mealType.isBlank()) throw new IllegalArgumentException("MealType must not be blank");
        if (foodName == null || foodName.isBlank()) throw new IllegalArgumentException("FoodName must not be blank");
        if (loggedAt == null) throw new IllegalArgumentException("LoggedAt must not be null");
    }

    public static MealEntry create(PatientId patientId,
                                    TenantId tenantId,
                                    LocalDate logDate,
                                    String mealType,
                                    String foodName,
                                    String quantity,
                                    String notes) {
        return new MealEntry(
                MealEntryId.generate(),
                patientId,
                tenantId,
                logDate,
                mealType.toUpperCase(),
                foodName,
                quantity,
                notes,
                Instant.now()
        );
    }
}
