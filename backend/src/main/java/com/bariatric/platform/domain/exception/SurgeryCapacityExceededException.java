package com.bariatric.platform.domain.exception;

import java.time.LocalDate;

/**
 * Thrown when a surgery cannot be scheduled because the clinical center has reached
 * its configured maximum daily surgery capacity.
 *
 * <p>Clinical context: each clinical center has a configurable {@code maxDailySurgeries}
 * limit based on its available operating rooms, staff, and ICU capacity. Exceeding this
 * limit would compromise patient safety and clinical quality. This exception is a
 * hard business rule that must never be overridden without an explicit capacity override
 * by an ADMIN-role user.
 */
public class SurgeryCapacityExceededException extends RuntimeException {

    private final String clinicalCenterId;
    private final LocalDate date;
    private final int currentCount;
    private final int maxCapacity;

    /**
     * Creates a SurgeryCapacityExceededException with full clinical context.
     *
     * @param clinicalCenterId the tenant/center that has reached capacity
     * @param date             the date for which capacity is exhausted
     * @param currentCount     the number of surgeries already scheduled
     * @param maxCapacity      the configured maximum for this center
     */
    public SurgeryCapacityExceededException(String clinicalCenterId, LocalDate date,
                                             int currentCount, int maxCapacity) {
        super(String.format(
                "Surgery capacity exceeded for center %s on %s: %d/%d slots used",
                clinicalCenterId, date, currentCount, maxCapacity));
        this.clinicalCenterId = clinicalCenterId;
        this.date = date;
        this.currentCount = currentCount;
        this.maxCapacity = maxCapacity;
    }

    /**
     * Returns the clinical center ID where capacity was exceeded.
     * Safe to include in API responses (non-PHI identifier).
     *
     * @return the clinical center UUID string
     */
    public String getClinicalCenterId() {
        return clinicalCenterId;
    }

    /**
     * Returns the date for which surgery capacity was exhausted.
     *
     * @return the date
     */
    public LocalDate getDate() {
        return date;
    }

    /**
     * Returns the number of surgeries already scheduled on that date.
     *
     * @return current surgery count
     */
    public int getCurrentCount() {
        return currentCount;
    }

    /**
     * Returns the configured maximum daily surgery capacity for this center.
     *
     * @return configured maximum
     */
    public int getMaxCapacity() {
        return maxCapacity;
    }
}
