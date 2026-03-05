package com.bariatric.platform.application.dto.response;

/**
 * Lightweight doctor summary for patient assignment dropdowns.
 * Contains only non-PHI identifiers safe for API exposure.
 */
public record DoctorSummaryResponse(
        /** Doctor's user UUID */
        String id,
        /** Doctor's username (email) — used as display name */
        String email
) {}
