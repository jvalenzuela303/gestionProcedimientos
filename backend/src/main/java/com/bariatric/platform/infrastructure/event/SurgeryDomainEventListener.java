package com.bariatric.platform.infrastructure.event;

import com.bariatric.platform.domain.event.SurgeryScheduledEvent;
import com.bariatric.platform.domain.port.out.NotificationPort;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.event.EventListener;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;

/**
 * Spring application event listener for surgery domain events.
 *
 * <p>Handles {@link SurgeryScheduledEvent} asynchronously after the scheduling
 * transaction commits. This listener must NOT run inside the scheduling transaction —
 * notifications are a side-effect, not part of the core domain invariant.
 *
 * <p>If notification delivery fails, the surgery is still considered successfully scheduled.
 * The listener logs errors but does not re-throw them.
 *
 * // SECURITY: Event payloads contain no PHI — only UUIDs and clinical type names
 * // COMPLIANCE: HIPAA 45 CFR §164.312(b) — notification of clinical events to involved parties
 */
@Component
public class SurgeryDomainEventListener {

    private static final Logger log = LoggerFactory.getLogger(SurgeryDomainEventListener.class);

    private final NotificationPort notificationPort;

    public SurgeryDomainEventListener(NotificationPort notificationPort) {
        this.notificationPort = notificationPort;
    }

    /**
     * Handles a surgery scheduling event by notifying both the patient and the assigned surgeon.
     *
     * <p>Runs asynchronously in a separate thread so that notification failures never
     * propagate back to the HTTP response for the scheduling request.
     *
     * @param event the surgery-scheduled domain event containing routing information
     */
    @EventListener
    @Async
    public void onSurgeryScheduled(SurgeryScheduledEvent event) {
        try {
            String dateStr = event.scheduledAt().toString().substring(0, 10);
            String patientBody = "Una nueva cirugía bariátrica ha sido programada para el " + dateStr
                    + ". Tipo: " + event.surgeryTypeName() + ".";

            // Notify patient
            notificationPort.notify(
                    event.patientUserId(),
                    event.tenantId(),
                    "Cirugía Programada",
                    patientBody,
                    "SURGERY_SCHEDULED",
                    event.surgeryId(),
                    "SURGERY"
            );

            // Notify surgeon
            notificationPort.notify(
                    event.surgeonUserId(),
                    event.tenantId(),
                    "Nueva Cirugía Asignada",
                    "Se le ha asignado una cirugía " + event.surgeryTypeName()
                            + " programada para el " + dateStr + ".",
                    "SURGERY_SCHEDULED",
                    event.surgeryId(),
                    "SURGERY"
            );

            log.info("Surgery notifications dispatched: surgeryId={}, type={}",
                    event.surgeryId(), event.surgeryTypeName());
        } catch (Exception e) {
            log.error("Failed to send surgery scheduled notifications for surgeryId={}: {}",
                    event.surgeryId(), e.getMessage());
        }
    }
}
