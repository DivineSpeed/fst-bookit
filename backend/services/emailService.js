/**
 * Email Service using Nodemailer
 *
 * Sends emails to students when a room reservation is confirmed.
 * Uses SMTP transport configured via environment variables.
 *
 * Env vars required:
 *   SMTP_HOST  — e.g. smtp.gmail.com
 *   SMTP_PORT  — e.g. 587
 *   SMTP_USER  — sender email address
 *   SMTP_PASS  — sender email password or app password
 *   EMAIL_FROM — display name + email, e.g. "FST BookIT <noreply@fst.ac.ma>"
 */

import nodemailer from 'nodemailer';

let transporter = null;

/**
 * Get or create the Nodemailer transporter (singleton).
 */
const getTransporter = () => {
  if (transporter) return transporter;

  transporter = nodemailer.createTransport({
    host: process.env.SMTP_HOST,
    port: parseInt(process.env.SMTP_PORT, 10) || 587,
    secure: parseInt(process.env.SMTP_PORT, 10) === 465, // true for port 465
    auth: {
      user: process.env.SMTP_USER,
      pass: process.env.SMTP_PASS,
    },
  });

  return transporter;
};

/**
 * Send an email to multiple recipients (BCC for privacy).
 *
 * @param {string[]} recipients - Array of email addresses
 * @param {string}   subject   - Email subject line
 * @param {string}   html      - HTML body content
 */
export const sendBulkEmail = async (recipients, subject, html) => {
  if (!recipients || recipients.length === 0) {
    console.warn('Email: No recipients provided, skipping');
    return null;
  }

  if (!process.env.SMTP_HOST || !process.env.SMTP_USER) {
    console.warn('Email: Missing SMTP configuration, skipping email');
    return null;
  }

  try {
    const transport = getTransporter();

    const info = await transport.sendMail({
      from: process.env.EMAIL_FROM || process.env.SMTP_USER,
      bcc: recipients, // BCC so students don't see each other's emails
      subject,
      html,
    });

    console.log(`Email sent to ${recipients.length} recipients. MessageId: ${info.messageId}`);
    return info;
  } catch (error) {
    // Email failures should never block the main operation
    console.error('Email send failed:', error.message);
    return null;
  }
};

/**
 * Builds a nicely formatted HTML email for a room reservation notification.
 *
 * @param {object} params
 * @param {string} params.resourceName  - e.g. "Room B201"
 * @param {string} params.reservedBy    - e.g. "Prof. Smith" or "Robotics Club"
 * @param {string} params.purpose       - Reservation purpose
 * @param {Date}   params.startTime     - Reservation start
 * @param {Date}   params.endTime       - Reservation end
 * @param {string} params.section       - Section name (if applicable)
 * @param {string} params.club          - Club name (if applicable)
 * @returns {string} HTML string
 */
export const buildReservationEmailHtml = ({ resourceName, reservedBy, purpose, startTime, endTime, section, club }) => {
  const start = new Date(startTime).toLocaleString('en-US', { dateStyle: 'full', timeStyle: 'short' });
  const end = new Date(endTime).toLocaleString('en-US', { dateStyle: 'full', timeStyle: 'short' });
  const target = section ? `Section: ${section}` : `Club: ${club}`;

  return `
    <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
      <div style="background: linear-gradient(135deg, #1a73e8, #0d47a1); padding: 20px; border-radius: 10px 10px 0 0; color: white;">
        <h1 style="margin: 0; font-size: 22px;">📚 FST BookIT — Room Reservation</h1>
      </div>
      <div style="background: #f8f9fa; padding: 20px; border: 1px solid #e0e0e0; border-top: none; border-radius: 0 0 10px 10px;">
        <p style="font-size: 16px; color: #333;">A room has been reserved for your <strong>${target}</strong>:</p>
        <table style="width: 100%; border-collapse: collapse; margin: 15px 0;">
          <tr><td style="padding: 8px; color: #666; width: 120px;">Room</td><td style="padding: 8px; font-weight: bold;">${resourceName}</td></tr>
          <tr style="background: #fff;"><td style="padding: 8px; color: #666;">Reserved by</td><td style="padding: 8px;">${reservedBy}</td></tr>
          <tr><td style="padding: 8px; color: #666;">Purpose</td><td style="padding: 8px;">${purpose || 'N/A'}</td></tr>
          <tr style="background: #fff;"><td style="padding: 8px; color: #666;">Start</td><td style="padding: 8px;">${start}</td></tr>
          <tr><td style="padding: 8px; color: #666;">End</td><td style="padding: 8px;">${end}</td></tr>
        </table>
        <p style="font-size: 13px; color: #999; margin-top: 20px;">This is an automated message from FST BookIT. Please do not reply.</p>
      </div>
    </div>
  `;
};
