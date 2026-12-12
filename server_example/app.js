import crypto from 'node:crypto';
import express from 'express';

const TTL_MS = 5 * 60 * 1000;
const MAX_PENDING_NONCES = 10000;

/** decodeToken must return only the Google-verified tokenPayloadExternal. */
export function createApp({ packageName, decodeToken, now = Date.now }) {
  if (!packageName || typeof decodeToken !== 'function') {
    throw new Error('packageName and decodeToken are required');
  }
  const app = express();
  app.disable('x-powered-by');
  // Sample only: production needs shared Redis with TTL and atomic GETDEL,
  // authentication, per-user/action nonce binding and rate limiting.
  // Run only ONE Node/pm2 process while using this in-memory Map.
  const nonces = new Map();
  app.use((_req, res, next) => {
    res.set('Cache-Control', 'no-store');
    next();
  });
  app.use(express.json({ limit: '16kb', strict: false }));

  app.get('/nonce', (_req, res) => {
    const time = now();
    // Lazy cleanup prevents expired challenges from accumulating indefinitely.
    for (const [nonce, expiry] of nonces) {
      if (expiry <= time) nonces.delete(nonce);
    }
    if (nonces.size >= MAX_PENDING_NONCES) {
      return res.status(429).json({ ok: false, reason: 'TOO_MANY_CHALLENGES' });
    }
    const nonce = crypto.randomBytes(32).toString('base64url');
    nonces.set(nonce, time + TTL_MS);
    return res.json({ nonce });
  });

  app.post('/verify', async (req, res) => {
    const token = req.body?.token;
    if (typeof token !== 'string' || !token.trim() || token.length > 16000) {
      return res.status(400).json({ ok: false, reason: 'INVALID_TOKEN' });
    }
    let payload;
    try {
      payload = await decodeToken(token);
    } catch (error) {
      // Never log the exception: googleapis errors may include the request token.
      const badToken = error?.response?.status === 400;
      return res.status(badToken ? 400 : 502).json({
        ok: false, reason: badToken ? 'TOKEN_DECODE_FAILED' : 'GOOGLE_API_ERROR',
      });
    }
    const fail = (reason) => res.status(403).json({ ok: false, reason });
    const request = payload?.requestDetails;
    const nonce = request?.nonce;
    const expiry = typeof nonce === 'string' ? nonces.get(nonce) : undefined;
    if (expiry === undefined) return fail('NONCE_UNKNOWN_OR_USED');
    // No await between lookup and removal: concurrent replays cannot both pass.
    // Consume on any decoded attempt, even if a subsequent check rejects it.
    nonces.delete(nonce);
    const time = now();
    if (expiry <= time) return fail('NONCE_EXPIRED');
    if (request.requestPackageName !== packageName ||
        payload?.appIntegrity?.packageName !== packageName) {
      return fail('PACKAGE_NAME_MISMATCH');
    }
    const rawTimestamp = request.timestampMillis;
    if (!((typeof rawTimestamp === 'string' && /^\d+$/.test(rawTimestamp)) ||
          typeof rawTimestamp === 'number')) return fail('INVALID_TIMESTAMP');
    const timestamp = Number(rawTimestamp);
    if (!Number.isSafeInteger(timestamp) || timestamp <= 0 || timestamp > time) {
      return fail('INVALID_TIMESTAMP');
    }
    if (time - timestamp > TTL_MS) return fail('TOKEN_EXPIRED');
    if (payload.appIntegrity.appRecognitionVerdict !== 'PLAY_RECOGNIZED') {
      return fail('APP_NOT_RECOGNIZED');
    }
    const verdicts = payload?.deviceIntegrity?.deviceRecognitionVerdict;
    if (Array.isArray(verdicts) && verdicts.includes('MEETS_VIRTUAL_INTEGRITY')) {
      return fail('VIRTUAL_DEVICE');
    }
    if (!Array.isArray(verdicts) || !verdicts.includes('MEETS_DEVICE_INTEGRITY')) {
      return fail('DEVICE_INTEGRITY_FAILED');
    }
    return res.json({ ok: true });
  });

  app.use((_req, res) => res.status(404).json({ ok: false, reason: 'NOT_FOUND' }));
  // Express requires four arguments for error middleware.
  app.use((error, _req, res, _next) => {
    const tooLarge = error?.type === 'entity.too.large';
    const invalidJson = error?.type === 'entity.parse.failed';
    res.status(tooLarge ? 413 : invalidJson ? 400 : 500).json({
      ok: false,
      reason: tooLarge ? 'BODY_TOO_LARGE' : invalidJson ? 'INVALID_JSON' : 'SERVER_ERROR',
    });
  });
  return app;
}
