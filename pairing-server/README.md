# AVOOZA Player 4.5 — future device linking

This is a local development implementation and an API contract for the future website, not a deployed service. It passes temporary M3U/Xtream sources from an authorized user to their own device; it never fetches provider URLs, sells media, or activates a Pro entitlement. Production hosting and the Google Play subscription remain separate.

## Development
Node 22.13+ (no npm dependencies):
```sh
node --test pairing-server/*.test.mjs
node pairing-server/server.mjs
```
The sample form is at http://127.0.0.1:8787/pair (local machine only). The mobile app deliberately rejects HTTP pairing origins. To connect a real test device, host the same API behind a valid HTTPS test origin; build the app with `--dart-define=AVOOZA_PAIRING_ORIGIN=https://your-verified-origin`. Do not use a placeholder in production. Without the flag website linking is visibly disabled; manual playlist setup stays available.

## API v1
- POST /v1/pair/start (JSON {device_id}) -> 201 {code, poll_token, expires_in}. Device ID is a public alias of four two-character alphanumeric pairs, e.g. A2-3T-BE-5Z. Code is eight random decimal digits (including leading zeros), valid up to 5 minutes, bound to the device ID. Poll token is 256 random bits, never included in the QR.
- QR opens /pair#device=DEVICE_ID&code=CODE. The browser removes the fragment from its history. No playlist URL, account password or permanent device key goes in a QR or URL.
- POST /v1/pair/claim (JSON {device_id, code, source}) -> 202. Source is {type:"m3u",url} or {type:"xtream",server,username,password}.
- POST /v1/pair/status, Authorization: Bearer POLL_TOKEN, JSON {} -> waiting or ready+source; the payload is consumed on first delivery. User must confirm import on the device.
- POST /v1/pair/cancel with bearer invalidates the session.
- 404 for expired/consumed sessions. Rate limiting, expiration, and a bounded request body are implemented. The server stores only transient sessions in local memory, hashes codes and polling tokens, and never logs or fetches URLs. Codes can be cancelled by the device; replay fails.

## Before hosting
Set PUBLIC_ORIGIN to the exact HTTPS website origin. Use a trusted TLS reverse proxy, secure production rate limits and max connections, health monitoring, abuse detection, and a shared short-TTL session store with encrypted source payloads for a multi-instance deployment. Audit privacy and retention and provide privacy disclosures. Do not retain source credentials or request bodies in access logs. Do not expose the development server directly to the Internet, and do not weaken TLS.
The internal installation identity and long-lived secret remain in secure local storage; only the public device alias is displayed. The short code is temporary and does not replace the secret. The device must explicitly confirm import. Apply hardened per-device and global abuse controls before public hosting. Linking does not activate a paid subscription. Trusted store entitlement remains the authority.

## Independent 15-day trial (4.7, development only)
The server may be started in explicitly insecure **local development** mode with
```sh
export TRIAL_DEV_ALLOW_UNATTESTED=1
export TRIAL_DB_PATH=/private/persistent/trials.sqlite
export TRIAL_HASH_KEY="$(openssl rand -hex 32)" # create once, then retain securely
node pairing-server/server.mjs
```
Never publicly deploy with TRIAL_DEV_ALLOW_UNATTESTED. Do not regenerate the live database key or wipe the database, since this would reset trial histories. Use encrypted persistent storage, backups, access controls and a stable secret manager. The default CLI does not enable trial routes. A production integration must inject a verifier that checks a replay-resistant, authenticated account/device assertion; the native bridge currently sends only a hashed Android identifier, not Play Integrity proof. This is not a production-ready anti-abuse mechanism.

POST /v1/trial/status and /v1/trial/start receive {device: lowercase 64-hex app-scoped SHA-256 hash}. Status never creates a row; start inserts once. A repeated start or new installation with the same subject returns the existing remaining seconds. The server persists a keyed HMAC and first start timestamp, not raw Android ID, temporary link code or playlist credentials. Responses: {status: "not_started"|"active"|"expired", remaining_seconds: 0..1296000}. Server clock determines expiry, not a local date. Device reset, app signing-key change or a new Android profile can change the subject. All device/account proof integration and privacy review remain prerequisites for production.
App uses the same configured HTTPS AVOOZA_PAIRING_ORIGIN, non-redirecting POST, explicit consent, and short lease with regular revalidation. No store transaction is initiated by the trial endpoint.


## Deployment verification (5.3)
After deploying to the verified HTTPS hostname (with valid certificate, secure reverse proxy and production safeguards above), verify `GET /healthz` returns HTTP 200 and JSON `{ "service": "avooza-player-pairing", "api_version": 1 }`; `/pair` must serve the actual pairing form. Configure the repository's `AVOOZA_PAIRING_ORIGIN` Actions variable to the final HTTPS origin **without** `/pair` or a redirect. Never use an unrelated or example domain. The private development service remains bound to loopback. A static website alone cannot generate or deliver the 8-digit codes. App 5.3 displays the unconfigured condition and distinguishes certificate, endpoint and redirect failures without exposing credentials. Test using dummy credentials before use with actual user data.
