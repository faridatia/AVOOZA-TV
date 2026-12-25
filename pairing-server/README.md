# AVOOZA PLAYER web and pairing service

Development branch based on Android 5.3 (d26596d). The landing page uses the repository launcher artwork. Arabic, Dutch, French and English share the same first-party assets. The player supplies no channels, films, content subscriptions or playlists.

## Run locally

Use a maintained Node 24 release. The service uses Node built-ins. From the repository root run

```sh
node --test pairing-server/*.test.mjs
node pairing-server/server.mjs
```

Open http://127.0.0.1:8787/ for the website. Real Android pairing requires HTTPS. For the browser test, install Playwright outside the deploy directory and set CHROME to a local Chromium executable or install the corresponding Playwright browser.

```sh
npm install --prefix /tmp/avooza-browser --no-save playwright
NODE_PATH=/tmp/avooza-browser/node_modules CHROME=/usr/bin/chromium node pairing-server/mobile.cjs
```

This suite checks layout widths, language direction, QR fragment cleanup and simulated app delivery. Use dummy data only. Browser tests never approve changes on an actual Android device. The trial fixture lives in memory and is separate from the production server.

## Pairing and data handling

* The Android app creates a session through POST `/v1/pair/start` with its public Device ID, optional verified trial assertion and management capability. The app alone receives the random 256-bit bearer token. A QR contains the same ID and temporary eight digits as the manual route in a fragment at `/pair#device=...&code=...`. Treat that fragment as private. It is removed on page load.
* POST `/v1/pair/check` verifies the ID and code and returns only the capability and verified trial state, if available. The website counts down a snapshot. It never grants access. Re-pair for an updated record. POST `/v1/pair/claim` consumes the code. A single HTTPS M3U URL or Xtream account can replace the active source. Only management-capable clients accept removal. No source credentials are sent from Android to the browser.
* The app polls POST `/v1/pair/status` using the bearer and receives one delivery. It prompts before changing secure device storage. Web acceptance means pending confirmation. The browser has no receipt of final user approval. Closing the confirmation leaves saved data unchanged. A lost delivery requires a fresh pairing. Cancellation uses POST `/v1/pair/cancel`. Pending deliveries are AES-256-GCM encrypted in memory with a process key. Sessions expire within five minutes and restarts discard them. There is no permanent cloud playlist library.
* Protect the QR and compare the source host on the actual device. Do not enter credentials for codes sent by another person. The public identifier alone grants no read or write access. Pairing is separate from PRO activation.
* Trial start requires explicit in-app consent. POST `/v1/trial/status` only reads. POST `/v1/trial/start` inserts the first timestamp once. The existing SQLite table stores a keyed digest of the app-scoped device hash. The 15-day interval is 1,296,000 seconds. Preserve the existing database AND key. Never import unverified development rows as real entitlements. A factory reset or signing identity change can change the Android identifier.
* Development-only unsigned trial mode is limited to the exact loopback origin with TRIAL_DEV_ALLOW_UNATTESTED=1, TRIAL_DB_PATH and an isolated TRIAL_HASH_KEY. Never expose this mode. Production uses Google Play Integrity Standard verdicts. The app binds the route, device hash and optional pairing alias to requestHash. The server requires matching signing identity, version, licensed app, recognized binary and device integrity. Standard token decoding provides replay protection. Repeated proof failures must not grant access. No hardware fingerprint, raw Android ID or playlist data goes to the trial database.

## Deployment checklist

1. Confirm ownership and DNS delegation for avooza.com. Confirm authorization for the host, main website and support mailbox. Review localized privacy and terms with the operator, including legal identity, data rights, lawful basis, retention and jurisdiction. Set the verified contact in SUPPORT_EMAIL. Review the dependency and abuse controls before launch.
2. On one dedicated Linux host, install a current Node 24 build at /usr/bin/node and a maintained Caddy release. Copy pairing-server read-only to /opt/avooza/pairing-server. Create an unprivileged avooza user and group. Install deploy/avooza.service in /etc/systemd/system and use a root-only /etc/avooza/player.env with the following fields. Keep secret values outside Git and shell history.

```ini
SUPPORT_EMAIL=
TRIAL_DB_PATH=/var/lib/avooza/trials.sqlite
TRIAL_HASH_KEY=
PLAY_PACKAGE=
PLAY_MIN_VERSION=54
PLAY_CERT_SHA256=
PLAY_TOKEN_FILE=/run/avooza-credentials/play-token
```

3. Use a persistent encrypted volume and a secret manager. TRIAL_HASH_KEY is the existing 64 hex character key or, only for a genuinely new installation, 32 random bytes encoded in hex. Take encrypted SQLite online backups before migration and daily thereafter using the SQLite backup API. Back up the stable secret separately and test restores. Never copy a running WAL database as a standalone file.
4. Link Play Console to a Google Cloud project, enable Play Integrity and provision a server identity for token decoding. Have a credential agent atomically refresh a short-lived access token with the playintegrity scope at PLAY_TOKEN_FILE, readable only by the service. PLAY_PACKAGE must be the published application ID. PLAY_CERT_SHA256 is the Play signing certificate SHA-256 digest in unpadded base64url. Confirm quota for repeat status checks. Use an internal Play testing track with the actual signing identity for device tests. An unsigned, sideloaded or profile preview cannot establish production trial eligibility.
5. The supplied unit uses loopback only. Install deploy/Caddyfile as an isolated site, or merge the site block into existing configuration. Caddy overwrites the client IP header. Never expose port 8787 or trust a client-supplied forwarding header. Limit public traffic to HTTPS and HTTP ACME/redirects. Set upstream abuse prevention and alerts without storing bodies, credentials or QR fragments. Use a single Node process for pairing. Multiple replicas require shared atomic session and rate stores. Caddy automatically requests its certificate after DNS and ports are ready.
6. Start the unit after systemd daemon-reload, validate and reload Caddy, check /healthz and /pair over public HTTPS, then add deploy/main-site.html to the www navigation. Run `node pairing-server/deploy/verify.mjs` from outside the hosting network. Verify the actual link visually too. The script checks DNS, TLS, headers, the API and the literal link. A redirect or a JavaScript-only link requires manual review.
7. Only after verification set GitHub Actions variables AVOOZA_PAIRING_ORIGIN=https://player.avooza.com and AVOOZA_PLAY_PROJECT to the numeric linked project. Dispatch the preview workflow on dev/player-web. Without the origin the Android app keeps manual setup and disables web pairing. The profile preview keeps the existing preview access behavior and cannot purchase. When building manually, include `implementation("com.google.android.play:integrity:1.5.0")` as in the workflow, preserve existing application identity and signing keys, and use the same defines. Test wrong codes, cancellation, confirmation, rejection and removal on a physical device.
8. Keep the prior app and web release available. Roll back by restoring the prior service directory and compatible config, preserving verified trial records and secrets. Never reset a trial database during rollback.

## Billing boundary

The annual and lifetime labels are prices for player functionality. Check the [Google Play Payments policy](https://support.google.com/googleplay/android-developer/answer/9858738), especially sections 2, 4, 8 and 9. Play-distributed digital features normally require Play Billing. External links, QR redirects and signup paths to outside payments require an applicable exception or eligibility, enrollment, disclosures and reporting. Confirm country and program eligibility in Play Console before any enablement. Keep the existing Android billing authority.

The production entry point mounts no payment routes. payments.mjs is a Stripe sandbox candidate pending provider approval. It rejects live keys and live events. The test annual order is a one-time 365-day pass. No automatic renewal is implemented. In an isolated test server inject sandbox() as payments and an authenticated test identity resolver as authenticateSandbox. The resolver must return an opaque server-owned 64-hex account key. Never use a public Device ID as account proof. POST /v1/payments/checkout accepts annual or lifetime. POST /v1/payments/webhook verifies raw Stripe signatures, timestamps, order, session, mode, amount, currency and payment status before an atomic entitlement update. POST /v1/payments/status reads the authenticated sandbox account. Browser return URLs cannot confer access.

No real merchant, purchased entitlements or RevenueCat data are connected. Before considering live checkout obtain approval, define account linking and reconciliation with Play/RevenueCat, implement refunds, disputes, tax, renewal and revocation handling, verify provider test deliveries and review compliance. Never substitute live keys in this sandbox.
