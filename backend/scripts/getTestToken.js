/**
 * Test Helper: Generates a Firebase ID token for Postman testing.
 *
 * What it does:
 *   1. Creates a custom token using Firebase Admin SDK
 *   2. Exchanges it for a real ID token via Firebase Auth REST API
 *   3. Creates a test user in MongoDB (if not exists)
 *   4. Prints the token — copy it into Postman's Authorization header
 *
 * Usage:
 *   node scripts/getTestToken.js              → creates/uses an admin test user
 *   node scripts/getTestToken.js teacher      → creates/uses a teacher test user
 *   node scripts/getTestToken.js club         → creates/uses a club test user
 *
 * Requires FIREBASE_API_KEY in .env
 *   → Find it in Firebase Console → Project Settings → General → Web API Key
 */

import 'dotenv/config';
import admin from '../config/firebase.js';
import connectDB from '../config/db.js';
import User from '../models/user.js';

const TEST_USERS = {
  admin: {
    uid: 'test-admin-uid',
    name: 'Test Admin',
    email: 'admin@test.com',
    role: 'admin',
  },
  teacher: {
    uid: 'test-teacher-uid',
    name: 'Test Teacher',
    email: 'teacher@test.com',
    role: 'teacher',
  },
  club: {
    uid: 'test-club-uid',
    name: 'Test Club',
    email: 'club@test.com',
    role: 'club',
  },
};

async function getTestToken() {
  const role = process.argv[2] || 'admin';
  const testUser = TEST_USERS[role];

  if (!testUser) {
    console.error(`Unknown role: ${role}. Use: admin, teacher, or club`);
    process.exit(1);
  }

  if (!process.env.FIREBASE_API_KEY) {
    console.error('\n❌ FIREBASE_API_KEY is missing from .env');
    console.error('   Find it in: Firebase Console → Project Settings → General → Web API Key\n');
    process.exit(1);
  }

  // Connect to MongoDB
  await connectDB();

  // Step 1: Create a custom token with Firebase Admin
  const customToken = await admin.auth().createCustomToken(testUser.uid);

  // Step 2: Exchange custom token for an ID token via Firebase REST API
  const response = await fetch(
    `https://identitytoolkit.googleapis.com/v1/accounts:signInWithCustomToken?key=${process.env.FIREBASE_API_KEY}`,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        token: customToken,
        returnSecureToken: true,
      }),
    }
  );

  const data = await response.json();

  if (!response.ok) {
    console.error('Failed to exchange token:', data.error?.message);
    process.exit(1);
  }

  const idToken = data.idToken;

  // Step 3: Create the test user in MongoDB if not exists
  let user = await User.findOne({ firebaseUid: testUser.uid });
  if (!user) {
    user = await User.create({
      firebaseUid: testUser.uid,
      name: testUser.name,
      email: testUser.email,
      role: testUser.role,
    });
    console.log(`\n✅ Created test user in MongoDB: ${testUser.name} (${testUser.role})`);
  } else {
    console.log(`\n✅ Using existing test user: ${testUser.name} (${testUser.role})`);
  }

  // Step 4: Print the token
  console.log('\n─── Copy this token into Postman ───');
  console.log(`\nBearer ${idToken}`);
  console.log('\n─── Postman setup ───');
  console.log('  Authorization tab → Type: Bearer Token → paste the token above');
  console.log(`  Token expires in ~1 hour. Re-run this script to get a new one.\n`);

  process.exit(0);
}

getTestToken().catch((err) => {
  console.error('Error:', err.message);
  process.exit(1);
});
