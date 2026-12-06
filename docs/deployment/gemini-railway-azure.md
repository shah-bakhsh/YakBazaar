# YakBazaar AI — Gemini Free Tier + Railway / Azure Deployment

## Provider: Google Gemini

Use the Gemini Developer API instead of a paid OpenAI API key. Official
Google AI Studio: https://aistudio.google.com/apikey.

**Recommended model:** `gemini-3.1-flash-lite`, listed with free-tier
input/output token access as of December 2026. The free tier has rate
limits, is not guaranteed in every region/account, and **Google may use
free-tier data to improve products**. Do not submit customer PII,
private transaction lines, business secrets, passwords or full invoices.
YakBazaar sends only allowlisted, aggregate shop metrics and the
merchant's question. For production-sensitive data, evaluate Google's
paid tier data policy before activation.

Dart service environment:

```text
AI_PROVIDER=gemini
GEMINI_MODEL=gemini-3.1-flash-lite
GEMINI_API_KEY=<set as a secret in the hosting dashboard>
HOST=0.0.0.0
PORT=8088
ALLOWED_ORIGINS=https://YOUR-TRUSTED-FLUTTER-WEB-ORIGIN
```

No Gemini key appears in GitHub or Flutter source; never enter it as a
Flutter `--dart-define`.

## Option A — Railway (recommended for quick demo)

**Account connection required:** Create or connect your Railway account and
authorize access to `shah-bakhsh/YakBazaar`. No deployment is performed
just by committing this guide.

1. Open https://railway.com/new and choose **Deploy from GitHub repo**.
2. Select `shah-bakhsh/YakBazaar` and deployment branch
   `feat/gemini-railway-deploy` for testing. Do not deploy `main`;
   the feature PRs have not been merged.
3. Railway detects the root `Dockerfile`. In **Settings → Deploy**, set
   the **Healthcheck Path** to `/healthz`, and configure a restart policy.
   As of December 2026 Railway **deprecated `railway.toml` for new services**;
   do not rely on old Config as Code. You can later migrate to Railway IaC
   through `railway config init` / `railway config plan`.
4. Set **Variables**: `AI_PROVIDER=gemini`,
   `GEMINI_MODEL=gemini-3.1-flash-lite`, `GEMINI_API_KEY` as a
   private secret, `HOST=0.0.0.0`, `ALLOWED_ORIGINS` to the EXACT web
   frontend origin. For a laptop development test, use
   `ALLOWED_ORIGINS=http://localhost:8080,http://127.0.0.1:8080`;
   replace these with your real HTTPS frontend before public launch.
   and optionally `PORT=8088`. Do not configure service-role keys.
5. Enable **Networking → Generate Domain**. Require HTTPS; Railway provides
   it for generated domains.
6. Open `https://YOUR-SERVICE.up.railway.app/healthz`. It must return
   `{"status":"ok","model_configured":true,"mode":"read_only"}`
   for the configured provider (other fields may also appear).
7. Restart the Flutter web client with:
   `flutter run -d chrome --web-port=8080 --dart-define=YAK_AI_SERVER_URL=https://YOUR-SERVICE.up.railway.app`
8. Sign in as the *actual shop owner*, open **More → Yak Assistant · AI model**
   and test a verified sales question. Test that a second account is denied.
9. Review usage, trial limits, billing and spending alerts before enabling
   public traffic. Railway does **not** guarantee free hosting indefinitely.

**Do not** publish a provider key or bearer token when reporting deployment
problems. Use sanitized server logs and health status only.

## Option B — Azure Container Apps (Malaysia West — NO ACR)

**This is the correct deployment for the tested Azure for Students account.**
The first attempt with `az containerapp up --source .` failed because
Azure Container Registry build APIs are unavailable in Malaysia West even
though Container Apps is supported. **Do not use that command again.**

Instead, GitHub Actions builds and publishes the Dart Docker image to
`ghcr.io/shah-bakhsh/yakbazaar-ai:latest`. Azure only **pulls** it.

See the [final Malaysia West deployment guide](azure-malaysiawest-ghcr.md)
for the exact commands and private Gemini secret setup. Summary:

```bash
cd ~/yakbazaar-ai-deploy
git pull --ff-only origin feat/gemini-railway-deploy
AZURE_LOCATION=malaysiawest bash tool/deploy_azure_containerapps.sh
AZURE_LOCATION=malaysiawest bash tool/deploy_azure_containerapps.sh --apply
```

The script reuses the existing successful `yakbazaar-ai-env` in
`rg-yakbazaar-ai`; creates/updates `yakbazaar-ai-dev` from the
published GHCR image; sets HTTPS ingress on port 8088, and validates
`/healthz`. It never creates an ACR or Log Analytics workspace.

Review student credits and the provider's AI privacy/data-use policies.
A successful Docker/GHCR build does **not** mean the Azure Container App
or Gemini API key are already configured.

Official references:
- https://docs.railway.com/config-as-code
- https://docs.railway.com/quick-start
- https://learn.microsoft.com/en-us/azure/container-apps/github-actions
- https://learn.microsoft.com/en-us/cli/azure/containerapp
- https://learn.microsoft.com/en-us/azure/container-apps/billing
- https://ai.google.dev/gemini-api/docs/pricing
- https://ai.google.dev/gemini-api/docs/api-key

## Release policy

A green CI run validates the Dart code and Docker build, **not** the paid
or free Gemini account entitlement. Full live deployment and provider
verification require connected hosting, a private user-owned API key,
real merchant acceptance testing, TLS/origin checks, distributed rate limiting,
billing controls and privacy approval for sending business summary data to AI.
