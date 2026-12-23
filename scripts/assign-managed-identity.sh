#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf 'Usage: %s <resource-group> <user-assigned-identity> <key-vault> <key-name> [subscription-id]\n' "$0" >&2
}

if [[ $# -lt 4 || $# -gt 5 ]]; then
  usage
  exit 2
fi

resource_group="$1"
identity_name="$2"
vault_name="$3"
key_name="$4"
subscription_id="${5:-}"
role_name="Key Vault Crypto Service Encryption User"

if ! command -v az >/dev/null 2>&1; then
  printf 'Error: Azure CLI (az) is required.\n' >&2
  exit 127
fi

if [[ -n "$subscription_id" ]]; then
  az account set --subscription "$subscription_id"
fi

if ! az account show --query id --output tsv >/dev/null; then
  printf 'Error: Azure CLI is not authenticated or no subscription is selected. Run az login and select the intended subscription.\n' >&2
  exit 1
fi

principal_id="$(az identity show \
  --resource-group "$resource_group" \
  --name "$identity_name" \
  --query principalId \
  --output tsv)"
if [[ -z "$principal_id" || "$principal_id" == "None" ]]; then
  printf 'Error: could not resolve the user-assigned identity principal ID.\n' >&2
  exit 1
fi

vault_id="$(az keyvault show \
  --name "$vault_name" \
  --query id \
  --output tsv)"
rbac_enabled="$(az keyvault show \
  --name "$vault_name" \
  --query properties.enableRbacAuthorization \
  --output tsv)"
if [[ -z "$vault_id" || "$vault_id" == "None" ]]; then
  printf 'Error: could not resolve the Key Vault resource ID.\n' >&2
  exit 1
fi
if [[ "$rbac_enabled" != "true" ]]; then
  printf 'Error: Key Vault is not configured for Azure RBAC. This script will not modify access policies; review the authorization model first.\n' >&2
  exit 1
fi

key_scope="${vault_id}/keys/${key_name}"
az keyvault key show \
  --vault-name "$vault_name" \
  --name "$key_name" \
  --query key.kid \
  --output tsv >/dev/null

existing_count="$(az role assignment list \
  --assignee-object-id "$principal_id" \
  --scope "$key_scope" \
  --query "[?roleDefinitionName=='${role_name}'] | length(@)" \
  --output tsv)"

if [[ "$existing_count" == "0" ]]; then
  assignment_id="$(az role assignment create \
    --assignee-object-id "$principal_id" \
    --assignee-principal-type ServicePrincipal \
    --role "$role_name" \
    --scope "$key_scope" \
    --query id \
    --output tsv)"
  printf 'Assigned "%s" at the specified key scope. Assignment: %s\n' "$role_name" "$assignment_id"
else
  printf 'The role "%s" is already assigned to this identity at the specified key scope.\n' "$role_name"
fi

printf 'Verify the Storage Account is configured to use this user-assigned identity and key. This script does not configure CMK.\n'