#!/usr/bin/env bash
# Deploy YakBazaar's Dart + Gemini backend from GitHub Container Registry.
# GitHub Actions builds the image. Azure does NOT create an ACR or build sources.
# PREVIEW by default; cloud creation only with an explicit --apply.
set -euo pipefail

cd "$(dirname "$0")/.."

RESOURCE_GROUP="${AZURE_RG:-rg-yakbazaar-ai}"
APP_NAME="${AZURE_APP:-yakbazaar-ai-dev}"
APP_ENV="${AZURE_ENV:-yakbazaar-ai-env}"
LOCATION="${AZURE_LOCATION:-malaysiawest}"
WEB_ORIGIN="${AZURE_WEB_ORIGIN:-http://localhost:8080}"
IMAGE="${YAK_AI_IMAGE:-ghcr.io/shah-bakhsh/yakbazaar-ai:latest}"

# Prevent typos or untrusted image substitution in the guided deployment.
if [[ "$IMAGE" != ghcr.io/shah-bakhsh/yakbazaar-ai:* ]]; then
  echo "Unsupported Docker image: $IMAGE"
  echo "Expected ghcr.io/shah-bakhsh/yakbazaar-ai:<published-tag>"
  exit 2
fi

if ! command -v az >/dev/null 2>&1; then
  echo "Azure CLI is not installed."
  echo "See: https://learn.microsoft.com/cli/azure/install-azure-cli-linux"
  exit 1
fi

if ! az account show >/dev/null 2>&1; then
  echo "No Azure session found. On your Ubuntu computer run: az login"
  exit 1
fi

echo "Azure account currently selected:"
az account show --query '{name:name,state:state}' -o table

echo
echo "YakBazaar AI deployment settings:"
printf '  Resource group:  %s\n  Container app:   %s\n  Environment:     %s\n  Azure region:    %s\n  Frontend origin: %s\n  Image:           %s\n' \
  "$RESOURCE_GROUP" "$APP_NAME" "$APP_ENV" "$LOCATION" "$WEB_ORIGIN" "$IMAGE"
echo

if [[ "${1:-}" != "--apply" ]]; then
  echo "PREVIEW ONLY. No Azure resources were created."
  echo "This script pulls a GitHub-built image; it does NOT create an Azure ACR."
  echo "Make the GHCR package public if its first published version is private."
  echo "The real deployment may use student credits or incur charges,"
  echo "including container usage and any existing Azure services."
  echo "Verify available Azure for Students credits, location and quotas first."
  echo "To deploy intentionally, run: bash tool/deploy_azure_containerapps.sh --apply"
  exit 0
fi

if [[ "${1:-}" != "--apply" || "$#" -ne 1 ]]; then
  echo "Usage: bash tool/deploy_azure_containerapps.sh [--apply]"
  exit 2
fi

read -r -p "Type DEPLOY to create billable Azure resources in this subscription: " confirm
if [[ "$confirm" != "DEPLOY" ]]; then
  echo "Cancelled. No Azure resources were created by this script."
  exit 0
fi

echo "Installing/upgrading Azure Container Apps CLI extension..."
az extension add --name containerapp --upgrade --yes

# IMPORTANT: Do not use 'az containerapp up --source .'. That forces an ACR
# build, and Azure Container Registry is NOT available in Malaysia West.
# Instead, use an image that GitHub Actions has ALREADY pushed to GHCR.
if ! az group show --name "$RESOURCE_GROUP" >/dev/null 2>&1; then
  echo "Missing resource group $RESOURCE_GROUP."
  echo "Expected your previously created YakBazaar Azure resource group."
  exit 1
fi

if ! az containerapp env show --resource-group "$RESOURCE_GROUP" \
    --name "$APP_ENV" >/dev/null 2>&1; then
  echo "Missing Container Apps environment $APP_ENV."
  echo "Do not recreate it blindly; investigate the existing resources."
  exit 1
fi

env_state="$(az containerapp env show \
  --resource-group "$RESOURCE_GROUP" --name "$APP_ENV" \
  --query 'properties.provisioningState' -o tsv)"
if [[ "$env_state" != "Succeeded" ]]; then
  echo "Container Apps environment is not ready (state: $env_state)."
  exit 1
fi

env_location="$(az containerapp env show \
  --resource-group "$RESOURCE_GROUP" --name "$APP_ENV" \
  --query location -o tsv)"
env_location_normalized="$(printf '%s' "$env_location" | tr -d ' ' | tr '[:upper:]' '[:lower:]')"
if [[ "$env_location_normalized" != "$LOCATION" ]]; then
  echo "Existing environment is in '$env_location', but selected '$LOCATION'."
  echo "Set AZURE_LOCATION to the existing environment location; do not create another."
  exit 1
fi

echo "Using existing Container Apps environment: $APP_ENV"
echo "Using prebuilt GitHub image: $IMAGE"
echo "No new Azure Container Registry is needed."

# Public GitHub packages can be pulled anonymously. If the first package is
# private, make it public in GitHub's package visibility settings BEFORE this.
if az containerapp show --resource-group "$RESOURCE_GROUP" \
    --name "$APP_NAME" >/dev/null 2>&1; then
  echo "Updating existing YakBazaar Container App (without building sources)..."
  az containerapp update \
    --resource-group "$RESOURCE_GROUP" \
    --name "$APP_NAME" \
    --image "$IMAGE" \
    --min-replicas 0 --max-replicas 1 \
    --cpu 0.25 --memory 0.5Gi \
    --set-env-vars \
      AI_PROVIDER=gemini \
      GEMINI_MODEL=gemini-3.1-flash-lite \
      HOST=0.0.0.0 \
      PORT=8088 \
      "ALLOWED_ORIGINS=$WEB_ORIGIN" \
    --output table
else
  echo "Creating YakBazaar Container App directly from prebuilt image..."
  az containerapp create \
    --resource-group "$RESOURCE_GROUP" \
    --name "$APP_NAME" \
    --environment "$APP_ENV" \
    --image "$IMAGE" \
    --ingress external \
    --target-port 8088 \
    --min-replicas 0 --max-replicas 1 \
    --cpu 0.25 --memory 0.5Gi \
    --env-vars \
      AI_PROVIDER=gemini \
      GEMINI_MODEL=gemini-3.1-flash-lite \
      HOST=0.0.0.0 \
      PORT=8088 \
      "ALLOWED_ORIGINS=$WEB_ORIGIN" \
    --output table
fi

# Microsoft's Azure Container Apps guidance recommends registering GHCR as
# the image source even for public GHCR images. No password is required.
echo "Registering public GitHub Container Registry with Container Apps..."
az containerapp registry set \
  --resource-group "$RESOURCE_GROUP" \
  --name "$APP_NAME" \
  --server ghcr.io \
  --output none

FQDN="$(az containerapp show \
  --name "$APP_NAME" --resource-group "$RESOURCE_GROUP" \
  --query 'properties.configuration.ingress.fqdn' -o tsv)"

if [[ -z "$FQDN" || "$FQDN" == "None" ]]; then
  echo "Azure created resources, but no public FQDN was returned."
  echo "Check Azure Portal → Container Apps → $APP_NAME → Ingress."
  exit 1
fi

echo
echo "Azure Container App URL: https://$FQDN"
echo "Checking public backend health (scale-to-zero cold start may take time)..."
if command -v curl >/dev/null 2>&1; then
  READY=0
  for i in $(seq 1 18); do
    if curl --fail --silent --show-error --max-time 12 \
      "https://$FQDN/healthz" >/tmp/yakbazaar-ai-azure-health.json 2>/dev/null; then
      READY=1
      break
    fi
    sleep 4
  done
  if [[ "$READY" != "1" ]]; then
    echo "Backend is NOT reachable yet. Do not report deployment complete."
    echo "Confirm GHCR package visibility is PUBLIC and check Azure revision state:"
    echo "az containerapp revision list -g $RESOURCE_GROUP -n $APP_NAME -o table"
    echo "The earlier failed Azure ACR build is not used by this image deployment."
    exit 1
  fi
  echo "HTTPS health endpoint responded:"
  cat /tmp/yakbazaar-ai-azure-health.json
  printf '\n'
fi
echo
echo "KEY STEP: The AI endpoint cannot answer until Gemini is configured."
echo "1. Azure Portal → Container Apps → $APP_NAME → Settings → Secrets."
echo "2. Create a secret named gemini-api-key with your private Gemini API key."
echo "3. Run:"
echo "   az containerapp update -g $RESOURCE_GROUP -n $APP_NAME --set-env-vars GEMINI_API_KEY=secretref:gemini-api-key"
echo "4. Check https://$FQDN/healthz shows model_configured: true."
echo "5. Launch Flutter with:"
echo "   flutter run -d chrome --web-port=8080 --dart-define=YAK_AI_SERVER_URL=https://$FQDN"
echo
echo "Review Azure credits/charges and do not publish customer data to a"
echo "Gemini free tier without understanding its data-use policy."
