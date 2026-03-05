package com.bariatric.platform.infrastructure.notification;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.MailException;
import org.springframework.mail.SimpleMailMessage;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.scheduling.annotation.Async;
import org.springframework.stereotype.Service;

/**
 * Asynchronous email delivery service for notification events.
 *
 * <p>This service is intentionally isolated from the {@link NotificationAdapter} so that
 * SMTP failures never propagate to — or block — the HTTP request thread. Email delivery
 * is best-effort: a failure is logged at WARN level and swallowed.
 *
 * <p>If no JavaMailSender is configured (spring.mail.host not set), email delivery is
 * silently skipped — the in-app notification is still persisted.
 *
 * <p>Email must never contain PHI. Subject lines and bodies are pre-composed by the
 * caller using generic clinical labels and reference IDs only.
 *
 * // COMPLIANCE: HIPAA 45 CFR §164.312(e)(1) — Transmission security:
 *               email bodies must not contain PHI in plaintext. Reference IDs only.
 */
@Service
public class NotificationEmailService {

    private static final Logger log = LoggerFactory.getLogger(NotificationEmailService.class);

    // Optional: JavaMailSender is only present if spring.mail.host is configured
    // SECURITY: @Autowired(required=false) prevents startup failure when SMTP is not configured
    @Autowired(required = false)
    private JavaMailSender mailSender;

    @Value("${spring.mail.from:noreply@bariatric-platform.com}")
    private String fromEmail;

    /**
     * Sends a plain-text email notification asynchronously.
     *
     * <p>This method runs in a separate thread pool managed by Spring's async executor.
     * Failures are swallowed with a WARN log to prevent disrupting the primary notification
     * persistence path. The email body must be pre-sanitized by the caller.
     *
     * <p>If JavaMailSender is not configured, this method is a no-op.
     *
     * @param to      recipient email address (obtained from users table — not PHI in this context)
     * @param subject email subject line (must not contain PHI)
     * @param body    plain text body (must not contain PHI — generic clinical labels only)
     */
    @Async
    public void sendEmail(String to, String subject, String body) {
        if (mailSender == null) {
            log.debug("JavaMailSender not configured — email notification skipped");
            return;
        }
        try {
            SimpleMailMessage message = new SimpleMailMessage();
            message.setFrom(fromEmail);
            message.setTo(to);
            message.setSubject(subject);
            message.setText(body);
            mailSender.send(message);
            log.info("Notification email sent to user (address masked for compliance)");
        } catch (MailException e) {
            // COMPLIANCE: HIPAA — do not log the recipient email in error messages
            log.warn("Failed to send notification email (non-fatal): {}", e.getMessage());
        } catch (Exception e) {
            log.warn("Unexpected error sending notification email (non-fatal): {}", e.getMessage());
        }
    }
}
