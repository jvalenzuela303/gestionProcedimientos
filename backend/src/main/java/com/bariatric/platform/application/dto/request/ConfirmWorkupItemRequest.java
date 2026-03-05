package com.bariatric.platform.application.dto.request;

/**
 * Request body for confirming a pre-operative workup item.
 *
 * <p>Used with {@code PUT /api/v1/patients/{patientId}/pre-op-workup/items/{itemId}/confirm}.
 */
public record ConfirmWorkupItemRequest(

        /** Optional clinical notes to attach to the confirmation. May be null or blank. */
        String notes

) {}
