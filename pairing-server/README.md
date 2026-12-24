# AVOOZA Player 4.5 — future device linking

This is a local development implementation and an API contract for the future website, not a deployed service. It passes temporary M3U/Xtream sources from an authorized user to their own device; it never fetches provider URLs, sells media, or activates a Pro entitlement. Production hosting and the Google Play subscription remain separate.

## Development
Node 20+ (no npm dependencies):
```sh
node --test pairing-server/server.test.mjs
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
