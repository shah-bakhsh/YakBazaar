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

## Malaysia West follow-up: Container Registry provider registration

On 2026-12-05 the Azure for Students subscription successfully created
`yakbazaar-ai-env` in **Malaysia West** with logging disabled.
The next `az containerapp up --source .` step stopped at
`MissingSubscriptionRegistration: Microsoft.ContainerRegistry` before
the Dart image was built. This is not a Container Apps environment failure.

In Azure Cloud Shell, using the same Azure for Students subscription:

```bash
az provider register --namespace Microsoft.ContainerRegistry --wait
az provider show --namespace Microsoft.ContainerRegistry \
  --query "{Provider:namespace,Status:registrationState}" -o table

cd ~/yakbazaar-ai-deploy
git pull --ff-only origin feat/gemini-railway-deploy
AZURE_LOCATION=malaysiawest bash tool/deploy_azure_containerapps.sh
AZURE_LOCATION=malaysiawest bash tool/deploy_azure_containerapps.sh --apply
```

Verify that the provider is `Registered` before `--apply`.
The corrected script checks provider registration and **reuses the
existing successful environment**. ACR itself has possible ongoing
student-credit costs, and its creation could still be blocked by a
different Azure policy, ACR quota, or subscription permissions. Do not
repeatedly re-create the environment or assume the app is live before
`az containerapp show` returns a real FQDN and `/healthz` works.

## Azure for Students: Log Analytics region-policy workaround

If `az containerapp up` fails with `RequestDisallowedByAzure` while it
auto-creates a `workspace-...` Log Analytics workspace, the **app has not
been deployed**. Check allowed regions in the Azure subscription's Policy →
Assignments → **Allowed resource deployment regions**:

```bash
SUB_ID="$(az account show --query id -o tsv)"
az policy assignment list --scope "/subscriptions/$SUB_ID" \
  --query "[?displayName=='Allowed resource deployment regions'].parameters.allowedLocations" \
  -o json
```

The policy's `allowedLocations.value` is more informative than
`az account list-locations`, which may list regions that are not permitted
by Azure for Students. If there is no visible policy or the allowlist is
empty, request clarification from Azure support. Do not randomly create
costly resources in many regions.

The corrected `tool/deploy_azure_containerapps.sh` **creates a Container
Apps environment first with `--logs-destination none`**, then uses
`az containerapp up --environment yakbazaar-ai-env` to reuse it. This
avoids the default auto-created Log Analytics workspace. It **does not**
bypass policy restrictions on the Container Apps environment or container
registry itself, and disables central Log Analytics logging until explicitly
configured later.

To retry using a **confirmed permitted region** (example placeholder):

```bash
git pull --ff-only origin feat/gemini-railway-deploy
AZURE_LOCATION=YOUR-ALLOWED-REGION bash tool/deploy_azure_containerapps.sh
AZURE_LOCATION=YOUR-ALLOWED-REGION bash tool/deploy_azure_containerapps.sh --apply
```

The existing `rg-yakbazaar-ai` resource group can be reused even if it
was originally created in a different region. Check its contents with
`az resource list -g rg-yakbazaar-ai -o table`. Do not delete any
other project's resources or modify the Microsoft-managed policy.

## Safest Azure for Students workflow (new)

The repo now includes `tool/deploy_azure_containerapps.sh`. On the
**user's Ubuntu machine** (which has their Azure login):

```bash
cd ~/AppDevelopment/FlutterApps/YakBazaar
git fetch origin
git switch feat/gemini-railway-deploy
git pull --ff-only origin feat/gemini-railway-deploy
az login
bash tool/deploy_azure_containerapps.sh         # dry-run; creates nothing
bash tool/deploy_azure_containerapps.sh --apply # explicitly approved cloud deployment
```

Before `--apply`, verify the selected subscription is **Azure for Students**,
it has credit remaining, and the chosen region supports Container Apps.
The script requires typing `DEPLOY` before creation, uses a new resource
group `rg-yakbazaar-ai` instead of touching existing Zentry resources, and
limits the app to one 0.25 vCPU / 0.5 GiB consumption replica with scale-to-zero.
It does not guarantee zero cost: registry and logging services may consume
student credits.

The first deployment intentionally has **no Gemini secret**. In Azure Portal,
go to the new Container App → Settings → Secrets and create
`gemini-api-key` privately. Then link that secret:

```bash
az containerapp update \
  --resource-group rg-yakbazaar-ai \
  --name yakbazaar-ai-dev \
  --set-env-vars GEMINI_API_KEY=secretref:gemini-api-key
```

Verify the HTTPS `/healthz` response includes `model_configured:true`,
then run Flutter with the real URL via `--dart-define=YAK_AI_SERVER_URL=`.
With the default development frontend origin, start Flutter on
`--web-port=8080`. Before any public frontend deployment, replace
`ALLOWED_ORIGINS` with only the trusted HTTPS frontend origin.

## Option B — Azure Container Apps (Azure for Students, if eligible)

Azure App Service **Free F1 does not support custom Docker containers**.
Use **Azure Container Apps Consumption** instead, subject to your
subscription's permissions and usage limits. Confirm Azure for Students
eligibility and price in the portal before creating resources.

With the Azure CLI installed, an active Azure subscription, and
`az login` completed, **first check out `feat/gemini-railway-deploy`** in
this local repository so Azure builds the correct feature code. Run the
command from the YakBazaar repository root:

```bash
az account show --query '{name:name,id:id}' -o table

# This creates cloud resources and may consume Azure credits.
az containerapp up \
  --name yakbazaar-ai-dev \
  --resource-group rg-yakbazaar-ai \
  --location eastus \
  --environment yakbazaar-ai-env \
  --source . \
  --ingress external \
  --target-port 8088
```

**Important:** Depending on Azure CLI version and repo permissions,
`containerapp up --repo` may create the resource group/environment,
request a container registry and build the local source. Before running it,
verify the right subscription, permitted location, branch `feat/gemini-railway-deploy`,
billing, and environment; this example is guidance, not an executed command.
Do **not** paste keys into a terminal command or shell history. In
**Azure Portal → Container App → Secrets**, create
`gemini-api-key` and reference it from the `GEMINI_API_KEY` environment
variable, along with `AI_PROVIDER=gemini`, `HOST=0.0.0.0`,
`PORT=8088`, and exact `ALLOWED_ORIGINS`. Set scaling/cost guardrails,
use the HTTPS FQDN, then perform the same `/healthz` and authenticated
Flutter verification as Railway.

Official references:
- https://docs.railway.com/config-as-code
- https://docs.railway.com/quick-start
- https://learn.microsoft.com/en-us/azure/container-apps/containerapp-up
- https://learn.microsoft.com/en-us/azure/container-apps/billing
- https://ai.google.dev/gemini-api/docs/pricing
- https://ai.google.dev/gemini-api/docs/api-key

## Release policy

A green CI run validates the Dart code and Docker build, **not** the paid
or free Gemini account entitlement. Full live deployment and provider
verification require connected hosting, a private user-owned API key,
real merchant acceptance testing, TLS/origin checks, distributed rate limiting,
billing controls and privacy approval for sending business summary data to AI.
