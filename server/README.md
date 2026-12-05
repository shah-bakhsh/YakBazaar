# Yak Assistant AI v0.4 — Standalone Dart Model Gateway

This backend is an **optional, genuine model-backed read-only** feature.
The original Yak Assistant *Smart Insights* screen remains rule-based and
continues to work without any provider account.

The model service is **not deployed** or paid for automatically. It requires
your own OpenAI API credentials, billed separately from ChatGPT subscriptions.
It never uses a Supabase service-role key and never changes business data.

## Architecture

Flutter (authenticated shop owner)
→ `POST /v1/assistant/query` (bearer Supabase access token, shop ID, question)
→ Dart API validates token at Supabase Auth `/auth/v1/user`
→ Dart API calls `assistant_shop_metrics` using the **same user's token**
→ Supabase validates the shop owner, enforces RLS, returns summaries
→ OpenAI Responses API with an **allowlisted get_shop_metrics** tool only
→ Dart API checks tool name/arguments and passes **redacted metrics**
→ model explanation returned to Flutter with visible provenance.

The provider key and full JWT never appear in model prompts or client source.
No customer names/phone numbers/credit line items or arbitrary SQL are sent.
All provider calls set `store: false` and have bounded outputs.

## Run locally (Ubuntu / Chrome / Linux)

Open a second Ubuntu terminal. From the YakBazaar repository root:

```bash
cd ~/AppDevelopment/FlutterApps/YakBazaar
bash tool/run_ai_server.sh
```

You will be prompted **without echo** for an OpenAI API key. The script
exports it only to the local Dart server process. You may alternatively
set `OPENAI_API_KEY` in a trusted process environment. Never commit a
key, use a Flutter `--dart-define` for a provider key, or send the key
in chat.

The default server listens on `http://127.0.0.1:8088`.
Check `http://127.0.0.1:8088/healthz`; `model_configured` should be
`true` when the server has a key. If the server is not configured, the
AI mode displays a clear error and the ordinary Smart Insights remain usable.

In your first terminal:

```bash
flutter pub get
flutter run -d chrome
```

Sign in with the shop owner account and choose **More → Yak Assistant · AI model**.
Try: "Please explain today’s sales and which products need restocking."

For an Android emulator running on the same laptop:
```bash
flutter run -d emulator-5554 \
  --dart-define=YAK_AI_SERVER_URL=http://10.0.2.2:8088
```
For a *physical phone*, a loopback URL cannot reach the laptop; use a
properly secured HTTPS deployment. Don't run a public HTTP server with an
unguarded provider key. HTTPS is mandatory for production.

## Container deployment (Railway or other Docker host)

The repository includes a root `Dockerfile` that compiles the Dart server
into a standalone executable and runs as a non-root process. It is not
deployed automatically and does not contain any API keys.

For a local container smoke test:

```bash
docker build -t yakbazaar-ai .
docker run --rm -p 8088:8088 yakbazaar-ai
curl http://127.0.0.1:8088/healthz
```

That starts **without** a model key and reports `model_configured:false`;
real chat calls return a 503 until the owner supplies an API key as a
**server-side secret environment variable**. For a hosted service, configure
`OPENAI_API_KEY` in the hosting provider's secret manager, set
`ALLOWED_ORIGINS` to the actual deployed Flutter web origin, and use a
provider-managed **HTTPS** domain. Do not copy secrets into the Dockerfile,
GitHub Actions or Flutter build. Add a per-user budget, monitoring and live
authorization checks before accepting public requests.

## Environment variables (server only)

- `OPENAI_API_KEY` — required to enable model calls; secret, never public.
- `OPENAI_MODEL` — optional; defaults to `gpt-4.1-mini`.
- `PORT` — optional; defaults to `8088`.
- `HOST` — defaults to `127.0.0.1` (loopback only); don't change to
  `0.0.0.0` without TLS/reverse proxy, firewall, abuse protection.
- `ALLOWED_ORIGINS` — comma-separated trusted origins for hosted deployments.
  Localhost origins are allowed **only when bound to loopback**.
- `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY` — default to the
  *public* YakBazaar project client configuration; never use a secret key.

The server always binds to the designated YakBazaar Supabase project; it
rejects other Supabase project URLs.

## Security and limitations

- **No writes**: no inventory/sales/credit mutation tools exist.
- Supabase Auth verifies the JWT. Supabase RLS+ownership checks enforce
  tenant isolation. The server selects shop metrics *before* model calls.
- Input 500 characters max; HTTP body 8 KiB max; 8 requests per user/minute
  **per server process**; OpenAI output capped. No persistent chat logs.
- Model can still make mistakes. This is assistance, not audited accounting.
- Refunds and other financial effects are unavailable in model mode.
- Local HTTP is allowed for emulator/development only. Production needs
  HTTPS, stricter auth hardening, distributed abuse protection, spending
  limits, observability, production secrets management, and a real merchant
  acceptance test.
- No provider credential or paid API test is included in GitHub CI;
  integration tests use a fake HTTP transport to verify the protocol and
  fail safely on malicious tool suggestions.

## API

`GET /healthz`: JSON readiness with `model_configured`.

`POST /v1/assistant/query`
```text
Authorization: Bearer <SUPABASE_SESSION_ACCESS_TOKEN>
Content-Type: application/json

{"business_id":"<SHOP_UUID>","question":"How much did I sell today?"}
```

Successful result:
```json
{"mode":"model","answer":"<provider-generated explanation>",
 "source":"Verified, read-only Supabase shop metrics"}
```

Errors return `{"error":"..."}` with HTTP 400,401,403,429,502 or 503.
These status codes should never be interpreted as a completed AI response.
