import admin from 'firebase-admin';
import { readFileSync } from 'fs';

// Load the service account key JSON file
// Download it from: Firebase Console → Project Settings → Service Accounts → Generate New Private Key
const serviceAccount = JSON.parse(
  readFileSync(new URL('../serviceAccountKey.json', import.meta.url), 'utf8')
);

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

export default admin;
