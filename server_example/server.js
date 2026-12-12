import { access } from 'node:fs/promises';
import { google } from 'googleapis';
import { createApp } from './app.js';

const packageName = process.env.PACKAGE_NAME;
const credentialsPath = process.env.GOOGLE_APPLICATION_CREDENTIALS;
const port = Number(process.env.PORT || 3000);
const host = process.env.HOST || '127.0.0.1';

async function start() {
  if (!packageName || !/^[a-zA-Z]\w*(\.[a-zA-Z]\w*)+$/.test(packageName)) {
    throw new Error('PACKAGE_NAME is required');
  }
  if (!credentialsPath) throw new Error('GOOGLE_APPLICATION_CREDENTIALS is required');
  if (!Number.isInteger(port) || port < 1 || port > 65535) throw new Error('Invalid PORT');
  await access(credentialsPath);
  const auth = new google.auth.GoogleAuth({
    keyFile: credentialsPath,
    scopes: ['https://www.googleapis.com/auth/playintegrity'],
  });
  const integrity = google.playintegrity({ version: 'v1', auth });
  const app = createApp({
    packageName,
    decodeToken: async (token) => {
      const { data } = await integrity.v1.decodeIntegrityToken({
        packageName,
        requestBody: { integrityToken: token },
      }, { timeout: 30000 });
      return data.tokenPayloadExternal;
    },
  });
  const server = app.listen(port, host, () => console.log('Integrity server is listening.'));
  server.on('error', () => {
    console.error('Unable to listen. Check HOST and PORT.');
    process.exitCode = 1;
  });
}

start().catch(() => {
  // Do not print upstream errors, credential paths, tokens or decoded payloads.
  console.error('Startup failed. Check PACKAGE_NAME, credentials and PORT.');
  process.exitCode = 1;
});
