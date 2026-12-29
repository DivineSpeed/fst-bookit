/**
 * Test Nodemailer: sends a sample reservation email to fstbookit@gmail.com
 *
 * Usage:  node scripts/testEmail.js
 *
 * Make sure .env has valid SMTP credentials before running.
 */

import 'dotenv/config';
import { sendBulkEmail, buildReservationEmailHtml } from '../services/emailService.js';

async function testEmail() {
  console.log('\n📧 Sending test email to fstbookit@gmail.com ...\n');

  const html = buildReservationEmailHtml({
    resourceName: 'Room B201',
    reservedBy: 'Dr. Ahmed',
    purpose: 'TP Informatique S4',
    startTime: new Date('2026-03-25T08:00:00Z'),
    endTime: new Date('2026-03-25T10:00:00Z'),
    section: 'LST-INFO-S4',
    club: null,
  });

  const result = await sendBulkEmail(
    ['your_email@example.com'],
    '📚 Room Reserved: Room B201',
    html
  );

  if (result) {
    console.log('✅ Email sent successfully!');
    console.log(`   MessageId: ${result.messageId}`);
  } else {
    console.log('❌ Email failed — check your SMTP config in .env');
  }

  process.exit(0);
}

testEmail().catch((err) => {
  console.error('💥 Error:', err.message);
  process.exit(1);
});
