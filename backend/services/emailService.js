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
 * Builds a premium HTML email for a room reservation notification.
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
  const parts = [];
  if (section) parts.push(`Section ${section}`);
  if (club) parts.push(`Club ${club}`);
  const target = parts.join(' & ');
  const year = new Date().getFullYear();

  return `
<!DOCTYPE html>
<html lang="en">
<head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1.0"></head>
<body style="margin:0;padding:0;background-color:#f0f2f5;font-family:'Segoe UI',Roboto,Helvetica,Arial,sans-serif;">

  <!-- Outer wrapper -->
  <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background-color:#f0f2f5;padding:32px 16px;">
    <tr><td align="center">

      <!-- Email card -->
      <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="max-width:580px;border-radius:16px;overflow:hidden;box-shadow:0 4px 24px rgba(0,0,0,0.08);">

        <!-- Header -->
        <tr>
          <td style="background:linear-gradient(135deg,#0d47a1 0%,#1565c0 40%,#00acc1 100%);padding:32px 36px;">
            <table role="presentation" cellpadding="0" cellspacing="0" width="100%">
              <tr>
                <td width="40" valign="middle">
                  <span style="font-size:32px;">📚</span>
                </td>
                <td style="padding-left:14px;" valign="middle">
                  <h1 style="margin:0;font-size:22px;font-weight:700;color:#ffffff;letter-spacing:0.5px;">FST BookIT</h1>
                  <p style="margin:4px 0 0;font-size:13px;color:rgba(255,255,255,0.8);font-weight:400;">Room Reservation Notification</p>
                </td>
              </tr>
            </table>
          </td>
        </tr>

        <!-- Body -->
        <tr>
          <td style="background-color:#ffffff;padding:36px;">

            <!-- Badge -->
            <table role="presentation" cellpadding="0" cellspacing="0" style="margin-bottom:24px;">
              <tr>
                <td style="background:linear-gradient(135deg,#e8f5e9,#c8e6c9);border-radius:24px;padding:8px 18px;">
                  <span style="font-size:13px;font-weight:600;color:#2e7d32;">✅ Reservation Confirmed</span>
                </td>
              </tr>
            </table>

            <p style="font-size:16px;color:#333333;margin:0 0 8px;line-height:1.6;">
              A room has been booked for <strong style="color:#0d47a1;">${target}</strong>.
              Here are the details:
            </p>

            <!-- Details card -->
            <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:#f8fafc;border-radius:12px;border:1px solid #e8edf2;margin:20px 0;">
              <tr>
                <td style="padding:20px 24px;border-bottom:1px solid #e8edf2;">
                  <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
                    <tr>
                      <td width="28" valign="top" style="padding-top:2px;">
                        <span style="font-size:18px;">🏫</span>
                      </td>
                      <td style="padding-left:12px;">
                        <p style="margin:0;font-size:12px;font-weight:600;color:#90a4ae;text-transform:uppercase;letter-spacing:0.8px;">Room</p>
                        <p style="margin:4px 0 0;font-size:16px;font-weight:700;color:#1a237e;">${resourceName}</p>
                      </td>
                    </tr>
                  </table>
                </td>
              </tr>
              <tr>
                <td style="padding:20px 24px;border-bottom:1px solid #e8edf2;">
                  <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
                    <tr>
                      <td width="28" valign="top" style="padding-top:2px;">
                        <span style="font-size:18px;">👤</span>
                      </td>
                      <td style="padding-left:12px;">
                        <p style="margin:0;font-size:12px;font-weight:600;color:#90a4ae;text-transform:uppercase;letter-spacing:0.8px;">Reserved by</p>
                        <p style="margin:4px 0 0;font-size:15px;color:#37474f;">${reservedBy}</p>
                      </td>
                    </tr>
                  </table>
                </td>
              </tr>
              <tr>
                <td style="padding:20px 24px;border-bottom:1px solid #e8edf2;">
                  <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
                    <tr>
                      <td width="28" valign="top" style="padding-top:2px;">
                        <span style="font-size:18px;">📝</span>
                      </td>
                      <td style="padding-left:12px;">
                        <p style="margin:0;font-size:12px;font-weight:600;color:#90a4ae;text-transform:uppercase;letter-spacing:0.8px;">Purpose</p>
                        <p style="margin:4px 0 0;font-size:15px;color:#37474f;">${purpose || 'Not specified'}</p>
                      </td>
                    </tr>
                  </table>
                </td>
              </tr>
              <tr>
                <td style="padding:20px 24px;border-bottom:1px solid #e8edf2;">
                  <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
                    <tr>
                      <td width="28" valign="top" style="padding-top:2px;">
                        <span style="font-size:18px;">🕐</span>
                      </td>
                      <td style="padding-left:12px;">
                        <p style="margin:0;font-size:12px;font-weight:600;color:#90a4ae;text-transform:uppercase;letter-spacing:0.8px;">Start</p>
                        <p style="margin:4px 0 0;font-size:15px;color:#37474f;">${start}</p>
                      </td>
                    </tr>
                  </table>
                </td>
              </tr>
              <tr>
                <td style="padding:20px 24px;">
                  <table role="presentation" width="100%" cellpadding="0" cellspacing="0">
                    <tr>
                      <td width="28" valign="top" style="padding-top:2px;">
                        <span style="font-size:18px;">🕕</span>
                      </td>
                      <td style="padding-left:12px;">
                        <p style="margin:0;font-size:12px;font-weight:600;color:#90a4ae;text-transform:uppercase;letter-spacing:0.8px;">End</p>
                        <p style="margin:4px 0 0;font-size:15px;color:#37474f;">${end}</p>
                      </td>
                    </tr>
                  </table>
                </td>
              </tr>
            </table>

            <!-- Info box -->
            <table role="presentation" width="100%" cellpadding="0" cellspacing="0" style="background:linear-gradient(135deg,#e3f2fd,#e1f5fe);border-radius:10px;border-left:4px solid #1565c0;margin-top:20px;">
              <tr>
                <td style="padding:16px 20px;">
                  <p style="margin:0;font-size:14px;color:#1565c0;line-height:1.5;">
                    💡 <strong>Note:</strong> Please be present at the scheduled time. If you have any questions, contact your teacher or club representative.
                  </p>
                </td>
              </tr>
            </table>

          </td>
        </tr>

        <!-- Footer -->
        <tr>
          <td style="background:#f8fafc;border-top:1px solid #e8edf2;padding:24px 36px;text-align:center;">
            <p style="margin:0 0 6px;font-size:13px;color:#90a4ae;">
              This is an automated notification from <strong style="color:#546e7a;">FST BookIT</strong>
            </p>
            <p style="margin:0;font-size:12px;color:#b0bec5;">
              Faculté des Sciences de Tunis · © ${year}
            </p>
          </td>
        </tr>

      </table>
      <!-- /Email card -->

    </td></tr>
  </table>

</body>
</html>
  `;
};
