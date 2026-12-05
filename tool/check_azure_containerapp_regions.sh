#!/usr/bin/env bash
# Check Azure for Students Container Apps environment preflight without creating
# cloud resources or spending Container Apps compute credits.
# Logging is omitted in this validation template because the 2024-03-01
# ARM provider may reject the literal destination string "none" even though
# the Azure CLI's --logs-destination none flag is supported.
# Validating this minimal ARM template is NOT equivalent to a real deploy.
set -euo pipefail

RESOURCE_GROUP="${AZURE_RG:-rg-yakbazaar-ai}"
REGIONS="${AZURE_TEST_REGIONS:-eastus2 centralus westus2 westeurope swedencentral malaysiawest}"

if ! command -v az >/dev/null 2>&1; then
  echo "Azure CLI is required; open the Azure Cloud Shell Bash terminal."
  exit 1
fi
if ! az account show >/dev/null 2>&1; then
  echo "Sign in with az login."
  exit 1
fi
if [[ "$(az group exists --name "$RESOURCE_GROUP")" != "true" ]]; then
  echo "Resource group $RESOURCE_GROUP does not exist; nothing was created."
  exit 1
fi

template="$(mktemp)"
errors="$(mktemp)"
trap 'rm -f "$template" "$errors"' EXIT

cat > "$template" <<'JSON'
{
  "$schema": "https://schema.management.azure.com/schemas/2019-04-01/deploymentTemplate.json#",
  "contentVersion": "1.0.0.0",
  "parameters": {
    "location": {"type": "string"}
  },
  "resources": [{
    "type": "Microsoft.App/managedEnvironments",
    "apiVersion": "2024-03-01",
    "name": "yakbazaar-ai-region-preflight-only",
    "location": "[parameters('location')]",
    "properties": {}
  }]
}
JSON

echo "Azure subscription: $(az account show --query name -o tsv)"
echo "Resource group: $RESOURCE_GROUP"
echo "Testing possible regions with minimal ARM provider validation; NO deployments."
echo "A passed validation does not guarantee resource creation."
echo
for location in $REGIONS; do
  printf '%-20s' "$location"
  if az deployment group validate \
    --resource-group "$RESOURCE_GROUP" \
    --template-file "$template" \
    --parameters "location=$location" \
    --validation-level Provider \
    --only-show-errors \
    --output none 2>"$errors"; then
    echo "PREFLIGHT PASSED (not a deployment)"
  else
    echo "BLOCKED or validation failed"
    # Keep full inner errors: truncated responses can hide whether this is
    # a student-region policy, capacity, unsupported SKU, or provider issue.
    sed -n '1,35p' "$errors"
  fi
done
echo
echo "No Container Apps resources were created by this validation script."
echo "If every region fails or results are inconclusive, request Azure Support"
echo "to review allowed resource deployment regions for Azure for Students."
