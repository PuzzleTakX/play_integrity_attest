import assert from 'node:assert/strict';
import { once } from 'node:events';
import test from 'node:test';
import { createApp } from '../app.js';

const packageName = 'com.example.test';
const initialTime = 1800000000000;

async function fixture(t, options = {}) {
  let time = initialTime;
  let payload;
  let decodeError;
  const app = createApp({ packageName, now: () => time,
    decodeToken: async (token) => {
      assert.equal(token, 'test-token');
      if (decodeError) throw decodeError;
      return structuredClone(payload);
    }, ...options });
  const server = app.listen(0, '127.0.0.1');
  await once(server, 'listening');
  t.after(() => new Promise((resolve) => server.close(resolve)));
  const base = `http://127.0.0.1:${server.address().port}`;
  const nonceResponse = await fetch(`${base}/nonce`);
  assert.equal(nonceResponse.status, 200);
  assert.equal(nonceResponse.headers.get('cache-control'), 'no-store');
  const { nonce } = await nonceResponse.json();
  assert.match(nonce, /^[A-Za-z0-9_-]{43}$/);
  assert.equal(Buffer.from(nonce, 'base64url').length, 32);
  payload = {
    requestDetails: { nonce, requestPackageName: packageName, timestampMillis: String(time) },
    appIntegrity: { packageName, appRecognitionVerdict: 'PLAY_RECOGNIZED' },
    deviceIntegrity: { deviceRecognitionVerdict: ['MEETS_DEVICE_INTEGRITY'] },
  };
  return { base, payload, setTime(value) { time = value; },
    setDecodeError(value) { decodeError = value; },
    verify: (body = { token: 'test-token' }) => fetch(`${base}/verify`, {
      method: 'POST', headers: { 'content-type': 'application/json' }, body: JSON.stringify(body),
    }),
  };
}

test('accepts a trusted device exactly once, including concurrent replays', async (t) => {
  const f = await fixture(t);
  const responses = await Promise.all([f.verify(), f.verify()]);
  assert.deepEqual(responses.map((r) => r.status).sort(), [200, 403]);
  const results = await Promise.all(responses.map((r) => r.json()));
  assert.ok(results.some((r) => r.ok === true));
  assert.ok(results.some((r) => r.reason === 'NONCE_UNKNOWN_OR_USED'));
});

const failures = [
  ['missing nonce', (p) => delete p.requestDetails.nonce, 'NONCE_UNKNOWN_OR_USED'],
  ['unknown nonce', (p) => p.requestDetails.nonce = 'unknown', 'NONCE_UNKNOWN_OR_USED'],
  ['request package', (p) => p.requestDetails.requestPackageName = 'wrong', 'PACKAGE_NAME_MISMATCH'],
  ['app package', (p) => p.appIntegrity.packageName = 'wrong', 'PACKAGE_NAME_MISMATCH'],
  ['old timestamp', (p) => p.requestDetails.timestampMillis = String(initialTime - 300001), 'TOKEN_EXPIRED'],
  ['future timestamp', (p) => p.requestDetails.timestampMillis = String(initialTime + 1), 'INVALID_TIMESTAMP'],
  ['missing timestamp', (p) => delete p.requestDetails.timestampMillis, 'INVALID_TIMESTAMP'],
  ['invalid timestamp', (p) => p.requestDetails.timestampMillis = 'no', 'INVALID_TIMESTAMP'],
  ['unrecognized app', (p) => p.appIntegrity.appRecognitionVerdict = 'UNRECOGNIZED_VERSION', 'APP_NOT_RECOGNIZED'],
  ['missing app', (p) => delete p.appIntegrity, 'PACKAGE_NAME_MISMATCH'],
  ['virtual device', (p) => p.deviceIntegrity.deviceRecognitionVerdict = ['MEETS_VIRTUAL_INTEGRITY', 'MEETS_DEVICE_INTEGRITY'], 'VIRTUAL_DEVICE'],
  ['untrusted device', (p) => p.deviceIntegrity.deviceRecognitionVerdict = ['MEETS_BASIC_INTEGRITY'], 'DEVICE_INTEGRITY_FAILED'],
  ['missing device verdict', (p) => delete p.deviceIntegrity, 'DEVICE_INTEGRITY_FAILED'],
];
for (const [name, mutate, reason] of failures) {
  test(`rejects ${name} and consumes the nonce when known`, async (t) => {
    const f = await fixture(t);
    mutate(f.payload);
    const response = await f.verify();
    assert.equal(response.status, 403);
    assert.deepEqual(await response.json(), { ok: false, reason });
  });
}

test('rejects a nonce at its five-minute expiry', async (t) => {
  const f = await fixture(t);
  f.setTime(initialTime + 300000);
  const response = await f.verify();
  assert.equal(response.status, 403);
  assert.equal((await response.json()).reason, 'NONCE_EXPIRED');
});

test('consumes nonce even when a later verdict fails', async (t) => {
  const f = await fixture(t);
  f.payload.appIntegrity.appRecognitionVerdict = 'UNEVALUATED';
  await f.verify();
  f.payload.appIntegrity.appRecognitionVerdict = 'PLAY_RECOGNIZED';
  assert.equal((await (await f.verify()).json()).reason, 'NONCE_UNKNOWN_OR_USED');
});

test('rejects invalid input without decoding', async (t) => {
  const f = await fixture(t);
  for (const body of [{}, { token: '' }, { token: 1 }, null]) {
    const response = await f.verify(body);
    assert.equal(response.status, 400);
    assert.equal((await response.json()).reason, 'INVALID_TOKEN');
  }
});

test('malformed JSON produces a safe JSON error', async (t) => {
  const f = await fixture(t);
  const response = await fetch(`${f.base}/verify`, {
    method: 'POST', headers: { 'content-type': 'application/json' }, body: '{',
  });
  assert.equal(response.status, 400);
  assert.deepEqual(await response.json(), { ok: false, reason: 'INVALID_JSON' });
});

test('upstream errors never expose their message', async (t) => {
  const f = await fixture(t);
  f.setDecodeError(new Error('private upstream details'));
  const response = await f.verify();
  assert.equal(response.status, 502);
  assert.deepEqual(await response.json(), { ok: false, reason: 'GOOGLE_API_ERROR' });
});

test('rejects malformed decoded payload', async (t) => {
  const f = await fixture(t, { decodeToken: async () => null });
  const response = await f.verify();
  assert.equal(response.status, 403);
  assert.equal((await response.json()).reason, 'NONCE_UNKNOWN_OR_USED');
});
