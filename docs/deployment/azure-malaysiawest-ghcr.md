# YakBazaar AI — Malaysia West final deployment (No Azure ACR)

**Purpose:** Deploy the *real* Dart Gemini AI backend in Azure Container Apps using
a container built on GitHub Actions. The code, API keys, and customer data do
**not** need to be rebuilt in Azure Container Registry.

## Why the previous Azure deployment failed

1. `eastus` was denied by Azure for Students regional policy.
2. `malaysiawest` **successfully created** `yakbazaar-ai-env` without
   Log Analytics, on December 5, 2026.
3. `az containerapp up --source .` attempted an **Azure Container Registry**
   build in the same region.
4. `Microsoft.ContainerRegistry/registries/listBuildSourceUploadUrl` is
   **unavailable in Malaysia West**, returning `NoRegisteredProviderFound`.
   Re-registering the provider or retrying `up --source` cannot fix a
   region-specific ACR build API limitation.

## Correct approach

GitHub Actions builds the exact repository Dockerfile, smoke-tests its
`/healthz` endpoint, and publishes:
`ghcr.io/shah-bakhsh/yakbazaar-ai:latest`.

Workflow:
`https://github.com/shah-bakhsh/YakBazaar/actions/workflows/publish-ai-container.yml`.

Azure Container Apps pulls the **already built** image, so no Azure Container
Registry is provisioned. The Docker image includes **no provider API key**.

### 1. Confirm GitHub image is public

In GitHub Actions, open the **Publish Yak Assistant container to GHCR**
workflow. It now has a **Verify anonymous pull for Azure Container Apps**
step. If it fails, navigate to your GitHub profile → **Packages** →
`yakbazaar-ai` → **Package settings** → **Danger Zone** → **Change visibility**
→ **Public**. GitHub defaults to a private package even for a public source
repository; public GHCR containers can be anonymously pulled. Publishing it
makes the Docker image accessible to anyone. It contains the already-public
YakBazaar Dart server and no secrets.

Do not start the Azure deployment until anonymous pull succeeds.

### 2. Refresh the existing Azure Cloud Shell repository

```bash
cd ~/yakbazaar-ai-deploy
git pull --ff-only origin feat/gemini-railway-deploy
bash -n tool/deploy_azure_containerapps.sh
```

### 3. Check existing resource group and environment

```bash
az resource list -g rg-yakbazaar-ai -o table
az containerapp env show -g rg-yakbazaar-ai -n yakbazaar-ai-env \
  --query '{name:name,location:location,state:properties.provisioningState}' -o json
```

The environment should say **Malaysia West** and **Succeeded**. Do not
recreate it.

### 4. Preview (no cloud changes)

```bash
AZURE_LOCATION=malaysiawest bash tool/deploy_azure_containerapps.sh
```

Check the image printed in the preview:
`ghcr.io/shah-bakhsh/yakbazaar-ai:latest`.
**There must be no ACR build**.

### 5. Deploy the prebuilt image (authorized Azure resources)

Review remaining student credits and costs before running:

```bash
AZURE_LOCATION=malaysiawest bash tool/deploy_azure_containerapps.sh --apply
```

Type `DEPLOY`. The script reuses the existing Container Apps environment,
creates or updates `yakbazaar-ai-dev` using `az containerapp create/update
--image`, configures `ghcr.io` as the public registry, limits
resources to 0.25 vCPU / 0.5 GiB / maximum 1 replica, and tests HTTPS
`/healthz`. It never executes `az containerapp up --source` and does not
create Azure Container Registry.

### 6. Put Gemini API key in Azure Container App Secrets

The public health endpoint will show `model_configured:false` until a
valid server-only Gemini key is configured.

Open Azure Portal → **Container Apps** → `yakbazaar-ai-dev`
→ **Settings → Secrets** → add secret name **`gemini-api-key`** with the
value from Google AI Studio. Never post it in chat, GitHub, Flutter or a
terminal command. Then link the secret:

```bash
az containerapp update \
  --resource-group rg-yakbazaar-ai \
  --name yakbazaar-ai-dev \
  --set-env-vars GEMINI_API_KEY=secretref:gemini-api-key
```

Verify:

```bash
FQDN="$(az containerapp show -g rg-yakbazaar-ai -n yakbazaar-ai-dev \
  --query properties.configuration.ingress.fqdn -o tsv)"
curl -fsS "https://$FQDN/healthz"
```

Expect `status:ok`, `mode:read_only`, and
`model_configured:true` before making an authenticated AI query.

### 7. Connect Flutter on Ubuntu

```bash
flutter run -d chrome --web-port=8080 \
  --dart-define=YAK_AI_SERVER_URL="https://YOUR-AZURE-FQDN"
```

Log in as the owner and select **More → Yak Assistant · AI model**.
The Dart API validates Supabase Auth and the owner-scoped metrics RPC before
sending aggregate-only metrics to Gemini. No customer PII is sent. Gemini's
free tier may use submitted content to improve Google products; business
figures may still be sensitive. Review provider terms first.

### 8. Inspect remaining resource costs

The failed `az containerapp up --source .` attempt may have left a
partially provisioned Azure Container Registry in the new resource group.
Use:

```bash
az resource list -g rg-yakbazaar-ai \
  --query "[].{Name:name,Type:type,Location:location}" -o table
```

The GHCR-based deployment **does not need an ACR**. If an unwanted ACR
exists, verify no other service needs it before deleting it from the Azure
Portal. Never delete the Container Apps environment, Zentry resources or the
whole resource group as a shortcut.

## Status

The Docker image has been built and published on GitHub Actions. Azure's
existing Malaysia West environment is successful. The actual Container App
requires execution from the user's authenticated Azure Cloud Shell, and a
private Gemini API key must be configured after creation. Do not describe
the AI as publicly deployed or provider-verified before these checks pass.
