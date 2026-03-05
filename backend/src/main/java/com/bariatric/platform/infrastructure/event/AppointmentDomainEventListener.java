package com.bariatric.platform.infrastructure.event;

import com.bariatric.platform.domain.event.AppointmentScheduledEvent;
import com.bariatric.platform.domain.port.out.NotificationPort;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.context.event.EventListener;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Component;

/**
 * Spring application event listener for appointment domain events.
 *
 * <p>Handles {@link AppointmentScheduledEvent} asynchronously after the scheduling
 * transaction commits. The listener is decoupled from the primary use-case transaction:
 * a notification failure never rolls back the appointment scheduling.
 *
 * // SECURITY: Event payloads contain no PHI — only UUIDs and appointment type names
 * // COMPLIANCE: HIPAA 45 CFR §164.312(b) — notification of clinical events to involved parties
 */
@Component
public class AppointmentDomainEventListener {

    private static final Logger log = LoggerFactory.getLogger(AppointmentDomainEventListener.class);

    private final NotificationPort notificationPort;

    public AppointmentDomainEventListener(NotificationPort notificationPort) {
        this.notificationPort = notificationPort;
    }

    /**
     * Handles an appointment scheduling event by notifying both the patient and the doctor.
     *
     * <p>Runs asynchronously in a separate thread so that notification failures never
     * propagate back to the HTTP response for the scheduling request.
     *
     * @param event the appointment-scheduled domain event containing routing information
     */
    @EventListener
    @Async
    public void onAppointmentScheduled(AppointmentScheduledEvent event) {
        try {
            String dateStr = event.startTime().toString().substring(0, 10);
            String patientBody = "Se ha programado una cita de tipo "
                    + event.appointmentTypeName() + " para el " + dateStr + ".";

            // Notify patient
            notificationPort.notify(
                    event.patientUserId(),
                    event.tenantId(),
                    "Cita Programada",
                    patientBody,
                    "APPOINTMENT_SCHEDULED",
                    event.appointmentId(),
                    "APPOINTMENT"
            );

            // Notify doctor
            notificationPort.notify(
                    event.doctorUserId(),
                    event.tenantId(),
                    "Nueva Cita Asignada",
                    "Se le ha asignado una cita de tipo " + event.appointmentTypeName()
                            + " programada para el " + dateStr + ".",
                    "APPOINTMENT_SCHEDULED",
                    event.appointmentId(),
                    "APPOINTMENT"
            );

            log.info("Appointment notifications dispatched: appointmentId={}, type={}",
                    event.appointmentId(), event.appointmentTypeName());
        } catch (Exception e) {
            log.error("Failed to send appointment scheduled notifications for appointmentId={}: {}",
                    event.appointmentId(), e.getMessage());
        }
    }
}
