# Sample verification server

Node.js 22+ (a maintained LTS release is recommended), Express and googleapis.
No credentials are included. `npm test` uses a fake Google decoder and real local
HTTP requests; it does not call Google or prove a device passes real attestation.

## Ubuntu setup

Copy this directory to your server, then run in that directory:

```bash
npm ci
cp .env.example .env
chmod 600 .env
nano .env
```

Set `PACKAGE_NAME` to your app's exact application ID. Set
`GOOGLE_APPLICATION_CREDENTIALS` to an absolute path **outside the repository**.
Keep `HOST=127.0.0.1` behind nginx; configure HTTPS before using a real token.

Create a private key directory on Ubuntu (as the same user that runs Node):

```bash
install -d -m 700 "$HOME/.config/play-integrity"
```

Upload the JSON from Windows PowerShell, replacing only the local path and SSH host:

```powershell
scp "C:\path\to\service-account.json" user@your-server:~/.config/play-integrity/credentials.json
```

Back on Ubuntu:

```bash
chmod 600 "$HOME/.config/play-integrity/credentials.json"
realpath "$HOME/.config/play-integrity/credentials.json"
```

Use the printed absolute **path**, never the key contents, in `.env`.
Then test and start:

```bash
npm test
npm start
```

In another terminal on Ubuntu:

```bash
curl --fail http://127.0.0.1:3000/nonce
```

For pm2 (version 7.1.4 checked in npm registry):

```bash
npm install -g pm2@7.1.4
pm2 start server.js --name play-integrity --node-args="--env-file=.env" --instances 1 --time
pm2 save
pm2 startup
```

Run the command that `pm2 startup` prints to enable boot startup. Run these pm2
commands **inside this directory** so the `.env` path resolves correctly.
After changing `.env`, use `pm2 restart play-integrity`. Keep a single process:
the Map is not shared and restarts invalidate all pending nonces.

## nginx / HTTPS

Example location inside your existing HTTPS nginx `server` block:

```nginx
location / {
    proxy_pass http://127.0.0.1:3000;
    proxy_set_header Host $host;
    proxy_set_header X-Forwarded-Proto $scheme;
    client_max_body_size 16k;
    proxy_read_timeout 45s;
}
```

Configure a valid TLS certificate for your own domain (for example with certbot),
and use that HTTPS URL in the app. Do not expose port 3000 publicly. Keep system
time synchronized. Outbound Google OAuth and `playintegrity.googleapis.com` access
is required. Do not enable request-body logging in nginx or other infrastructure.

## Contract and policy

* `GET /nonce` → `200 {"nonce":"…"}`. 32 random bytes, base64url, five-minute TTL.
* `POST /verify`, JSON `{"token":"…"}` → `200 {"ok":true}` or
  `{"ok":false,"reason":"CODE"}`.
* Invalid input/decode: 400; oversized body: 413; policy rejection: 403;
  challenge-capacity exhaustion: 429; Google/network/auth failure: 502.
* Reasons: `NONCE_UNKNOWN_OR_USED`, `NONCE_EXPIRED`, `PACKAGE_NAME_MISMATCH`,
  `INVALID_TIMESTAMP`, `TOKEN_EXPIRED`, `APP_NOT_RECOGNIZED`, `VIRTUAL_DEVICE`,
  `DEVICE_INTEGRITY_FAILED`, `INVALID_TOKEN`, `INVALID_JSON`, `TOKEN_DECODE_FAILED`,
  `GOOGLE_API_ERROR`, `TOO_MANY_CHALLENGES`, `BODY_TOO_LARGE`, `NOT_FOUND`, `SERVER_ERROR`.

After Google decoding, the server consumes the nonce before subsequent checks,
so retries need a **fresh challenge**. Both package names must match, timestamps
must be valid and at most five minutes old (future timestamps fail), the app must
be Play-recognized, and the device verdict must include `MEETS_DEVICE_INTEGRITY`.
`MEETS_VIRTUAL_INTEGRITY` always fails, even alongside a device label.

Production must replace the Map with Redis TTL + atomic GETDEL, bind challenges
to an authenticated user/session/action and rate-limit both endpoints (especially
the Google decode call). The current outstanding-nonce cap only bounds memory;
it is not a request rate limit. Enforce sensitive operations on the server after
verification; trusting a UI success flag is bypassable. This sample does not
check Play account licensing or pin an explicit certificate digest/version.

The sample never logs tokens or decoded payloads. Never embed credentials in the
app or share their contents. Environment files and credential JSON files are
ignored; always store keys outside the repository. Tests verify server logic only.
End-to-end validation requires real Cloud/Play configuration and a Play-installed app.
