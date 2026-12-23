# VetAware AI Worker (free-tier deployment)

This is the Spark-compatible AI backend alternative. It uses Cloudflare Workers
and Cloudflare Workers AI instead of Firebase Cloud Functions, so it does not
require Firebase Blaze or a Gemini API key.

## Free-tier limits and safety

- Model: `@cf/zai-org/glm-4.7-flash` (Cloudflare lists it as available on Workers Free).
- Workers AI free allocation: 10,000 Neurons/day. Requests stop when the free
  allocation is exhausted; do not upgrade the account to Workers Paid.
- Workers Free: 100,000 Worker requests/day and 10 ms CPU/request.
- KV Free: 100,000 reads/day and 1,000 writes/day. This worker uses one KV write
  per accepted AI request, so its global free-tier ceiling is at most 1,000
  accepted requests/day (often lower because of the 30-per-user cap). When
  KV's free write quota is exhausted, the worker fails closed with a 429;
  it does not upgrade the account or create billable usage.
- The model page lists zero data retention. The worker itself does not log or
  persist prompt text. Firebase consent is checked on every request.
- KV rate limiting is best-effort under concurrent requests because KV is
  eventually consistent. The Cloudflare AI free daily quota is the additional
  provider-level hard stop.
- The service never enables billing or upgrades the Cloudflare plan.

## One-time Cloudflare setup

1. Create/sign in to a Cloudflare account and remain on the Free plan.
   If setup asks you to upgrade, enable billing, or add a payment method,
   stop; do not proceed.
2. Install Wrangler and authenticate locally:

   ```powershell
   npm install --global wrangler
   wrangler login
   ```

3. From this directory, create the KV namespace:

   ```powershell
   wrangler kv namespace create AI_RATE_LIMITS
   ```

4. Copy the returned namespace ID into `wrangler.toml`, replacing
   `REPLACE_WITH_AI_RATE_LIMITS_NAMESPACE_ID`.
5. Set the Firebase Web API key as a Worker secret (it is a public client key,
   but configure it server-side here rather than embedding another copy):

   ```powershell
   wrangler secret put FIREBASE_WEB_API_KEY
   ```

   Use the Web API key from the local Firebase options for project
   `vetaware-ai-a4`. Never put service-account credentials here.
6. Deploy:

   ```powershell
   wrangler deploy
   ```

7. Test `https://YOUR-WORKER.YOUR-SUBDOMAIN.workers.dev/health`.
   The URL is account-specific; do not guess it.

## Connect Flutter

Build the app with the deployed Worker URL:

```powershell
flutter build web --release --dart-define=VETAWARE_AI_WORKER_URL=https://YOUR-WORKER.YOUR-SUBDOMAIN.workers.dev
```

The app continues to use the Firebase callable when the define is absent.
When configured, the Worker receives the Firebase ID token and the same
consent-gated conversation payload. If the Worker or free AI quota is
unavailable, the UI falls back to the existing labelled guided triage.

## Local checks

```powershell
npm test
```

No deployment or billing action is performed by the repository CI.
