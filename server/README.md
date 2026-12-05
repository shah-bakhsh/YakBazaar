# Yak Assistant — Dart AI Backend

A standalone **Dart** HTTP server that securely connects YakBazaar Flutter to
an optional large language model. The Flutter app still uses **only Dart**.
The existing **Smart Insights** mode remains available without any AI key.

## Providers

**Default / recommended for a student demonstration:** Google Gemini
(`AI_PROVIDER=gemini`, `GEMINI_MODEL=gemini-3.1-flash-lite`). Gemini has a
limited free tier for eligible accounts and regions. Get your own key at
https://aistudio.google.com/apikey.

**Optional alternative:** OpenAI
(`AI_PROVIDER=openai`, `OPENAI_MODEL=gpt-4.1-mini`).

**Privacy:** Google states Gemini's **free-tier prompts may be used to
improve Google's products**. YakBazaar therefore sends only an allowlisted
aggregate shop summary (no per-customer credit records, names, phone numbers,
CNICs or passwords) and the merchant's question. For production confidential
business data, compare paid-tier terms and obtain proper user consent.
Do not promise free usage forever: free quotas, eligibility and billing vary.

## Use on Ubuntu (Chrome)

In Terminal 1:

```bash
cd ~/AppDevelopment/FlutterApps/YakBazaar
bash tool/run_ai_server.sh
```

The script requests your Gemini key **without echoing it**. This key is
available only to the Dart server process; do not paste it into chat,
Flutter source code, a GitHub issue, an `--dart-define`, or a tracked file.

The local API listens on `127.0.0.1:8088` and accepts:
- `GET /healthz`: `status:ok`, `mode:read_only`,
  `model_configured:true` only when the selected provider has a key.
- `POST /v1/assistant/query`: JSON `business_id`, `question`; requires
  `Authorization: Bearer <Supabase session access token>`.

In Terminal 2:

```bash
cd ~/AppDevelopment/FlutterApps/YakBazaar
flutter pub get
flutter run -d chrome
```

Open **More → Yak Assistant · AI model** as your merchant account.
Ask: "How are today's sales and what do I need to restock?"

For the Android emulator running on the same laptop, use
`--dart-define=YAK_AI_SERVER_URL=http://10.0.2.2:8088`.
A physical phone needs a secured HTTPS server reachable from that phone.

To use OpenAI instead of Gemini locally (optional), run in the server
terminal: `AI_PROVIDER=openai bash tool/run_ai_server.sh`.
The script then prompts privately for the OpenAI key.

## Security design

1. Dart server validates the bearer token against Supabase Auth.
2. It calls `assistant_shop_metrics` **with the same user's JWT**, so
   Supabase validates shop ownership and RLS. No service-role key is used.
3. A static allowlist removes extra fields, including accidental PII, from
   the analytics JSON.
4. Gemini receives one bounded, read-only prompt containing the verified
   aggregate metrics; it **does not** receive arbitrary SQL tools or the JWT.
   OpenAI retains its separately tested read-only function-call path.
5. The API rejects unavailable provider keys, unauthorized shops, bad
   requests, unsupported tool responses and rate-limit errors.
6. No inventory/sale/credit/checkout write endpoint is exposed.

The service has local per-user throttling, input bounds and basic HTTP
timeouts. Production still needs distributed rate limits, cost alerts,
monitoring, verified CORS and HTTPS deployment, privacy review, and
end-to-end merchant acceptance testing. An AI answer is not audited finance.

## Deployment

The root `Dockerfile` compiles the Dart server into a minimal non-root
container. **It does not contain any provider key.**

For current Railway and Azure Container Apps steps see
[Gemini + Railway/Azure deployment](../docs/deployment/gemini-railway-azure.md).

For Railway, create a GitHub-connected service from the branch
`feat/gemini-railway-deploy`, set health path `/healthz` in the
service dashboard, configure `AI_PROVIDER=gemini`, `HOST=0.0.0.0`,
`GEMINI_MODEL=gemini-3.1-flash-lite`, and set `GEMINI_API_KEY`
as a server-side **secret**. Set `ALLOWED_ORIGINS` to the exact frontend origin. For a local
Chrome demo use a fixed Flutter port `--web-port=8080` and temporarily
allow `http://localhost:8080`; for public deployment use only your
trusted HTTPS web origins. Never share or log these keys.

Railway Config as Code (`railway.toml`) was deprecated for new services
in late 2026. This repo deliberately uses the Dockerfile plus dashboard
settings to avoid incompatible legacy configuration.

Production Flutter must use a secure HTTPS endpoint:
```bash
flutter run -d chrome \
  --dart-define=YAK_AI_SERVER_URL=https://YOUR-AI-SERVICE.example
```

**Deployment status:** Not hosted by this repo alone; a connected hosting
account, private provider key and live verification are still required.
