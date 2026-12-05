#!/usr/bin/env bash
# Deploy YakBazaar's Dart + Gemini backend to Azure Container Apps.
# PREVIEW by default; cloud creation only with an explicit --apply.
set -euo pipefail

cd "$(dirname "$0")/.."

RESOURCE_GROUP="${AZURE_RG:-rg-yakbazaar-ai}"
APP_NAME="${AZURE_APP:-yakbazaar-ai-dev}"
APP_ENV="${AZURE_ENV:-yakbazaar-ai-env}"
LOCATION="${AZURE_LOCATION:-eastus}"
WEB_ORIGIN="${AZURE_WEB_ORIGIN:-http://localhost:8080}"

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
printf '  Resource group:  %s\n  Container app:   %s\n  Environment:     %s\n  Azure region:    %s\n  Frontend origin: %s\n' \
  "$RESOURCE_GROUP" "$APP_NAME" "$APP_ENV" "$LOCATION" "$WEB_ORIGIN"
echo

if [[ "${1:-}" != "--apply" ]]; then
  echo "PREVIEW ONLY. No Azure resources were created."
  echo "The real deployment may use student credits or incur charges,"
  echo "including container registry, environment logs and container usage."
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

echo "Registering Azure Container Apps provider..."
az provider register --namespace Microsoft.App --wait

# 'az containerapp up --source .' builds the Dart Dockerfile in an Azure
# Container Registry (ACR). Student subscriptions may not have the ACR
# resource provider registered by default. Register it before ACR creation;
# provider registration itself creates no registry.
echo "Checking Azure Container Registry provider registration..."
acr_state="$(az provider show --namespace Microsoft.ContainerRegistry \
  --query registrationState -o tsv)"
if [[ "$acr_state" != "Registered" ]]; then
  echo "Registering Microsoft.ContainerRegistry (current state: $acr_state)..."
  if ! az provider register --namespace Microsoft.ContainerRegistry --wait; then
    echo "Azure refused Container Registry provider registration."
    echo "This may require subscription Owner/Contributor rights, or"
    echo "Microsoft support if Azure for Students restricts this service."
    echo "No Docker build or Container App was attempted by this invocation."
    exit 1
  fi
fi
acr_state="$(az provider show --namespace Microsoft.ContainerRegistry \
  --query registrationState -o tsv)"
if [[ "$acr_state" != "Registered" ]]; then
  echo "Container Registry provider state is still: $acr_state."
  echo "The Azure container build must wait until it is Registered."
  exit 1
fi
echo "Container Registry provider is Registered."

# The Azure for Students subscription may restrict Log Analytics locations.
# Creating an environment without Log Analytics avoids the *automatic* workspace
# creation that the default 'az containerapp up' command tries first.
# Azure region policy STILL applies to the Container Apps environment itself.
if ! az group show --name "$RESOURCE_GROUP" >/dev/null 2>&1; then
  echo "Creating new YakBazaar-only resource group..."
  az group create --name "$RESOURCE_GROUP" --location "$LOCATION" --output none
fi

if az containerapp env show \
    --resource-group "$RESOURCE_GROUP" \
    --name "$APP_ENV" >/dev/null 2>&1; then
  echo "Reusing existing Container Apps environment: $APP_ENV"
  state="$(az containerapp env show --resource-group "$RESOURCE_GROUP" \
      --name "$APP_ENV" --query 'properties.provisioningState' -o tsv)"
  if [[ "$state" != "Succeeded" ]]; then
    echo "Existing environment state is $state; fix or remove this failed"
    echo "YakBazaar-only environment before trying again."
    exit 1
  fi
else
  echo "Creating Container Apps environment WITHOUT Log Analytics workspace..."
  if ! az containerapp env create \
      --resource-group "$RESOURCE_GROUP" \
      --name "$APP_ENV" \
      --location "$LOCATION" \
      --logs-destination none; then
    echo "Azure rejected environment creation. Check the student's allowed"
    echo "deployment regions in Azure Policy > Assignments, then retry with:"
    echo "AZURE_LOCATION=<permitted-region> bash tool/deploy_azure_containerapps.sh --apply"
    echo "No app was deployed. Do not assume the resource group is empty."
    exit 1
  fi
fi

echo "Deploying YakBazaar's Dockerfile into this existing environment..."
az containerapp up \
  --name "$APP_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --location "$LOCATION" \
  --environment "$APP_ENV" \
  --source . \
  --ingress external \
  --target-port 8088

echo "Applying scale-to-zero, small CPU/memory and safe environment defaults..."
az containerapp update \
  --name "$APP_NAME" \
  --resource-group "$RESOURCE_GROUP" \
  --min-replicas 0 \
  --max-replicas 1 \
  --cpu 0.25 \
  --memory 0.5Gi \
  --set-env-vars \
    AI_PROVIDER=gemini \
    GEMINI_MODEL=gemini-3.1-flash-lite \
    HOST=0.0.0.0 \
    PORT=8088 \
    "ALLOWED_ORIGINS=$WEB_ORIGIN"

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
echo "Checking health endpoint..."
if command -v curl >/dev/null 2>&1; then
  curl --fail --show-error --silent --max-time 30 "https://$FQDN/healthz" || \
    echo "Health check unsuccessful. Inspect Container App logs in Azure Portal."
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
