# Security Configuration

This document describes the configuration target and evidence needed. It does not assert that any Azure setting is currently active. Use the Azure portal, Azure CLI/PowerShell, or approved policy tooling to verify the deployed values, and keep identifiers redacted in public evidence.

## Identity and access

- Use Microsoft Entra ID for administrator authentication and require MFA/Conditional Access as appropriate to organizational policy.
- Prefer scoped Azure RBAC assignments and privileged, time-limited elevation for administrative operations. Review both control-plane and Blob data-plane roles; a management role does not automatically imply the exact data access expected.
- Use a user-assigned managed identity for the Storage Account CMK integration. Do not put storage account keys, SAS tokens, client secrets, passwords, or connection strings in scripts or repository files.
- Use **Key Vault Crypto Service Encryption User** for the encryption identity at the narrowest supported key scope. Confirm Key Vault is configured for Azure RBAC if using this role; legacy access policies require a different authorization procedure.
- Review role assignments for inherited/broad access and remove unneeded grants through an approved change process.

## Network controls

- VM NIC has no public IP; administrative access is through Azure Bastion.
- Blob data access uses an approved private endpoint and correct `privatelink.blob.core.windows.net` DNS integration. Disable public network access after private access is tested, unless an explicitly approved exception exists.
- If Key Vault is required to be privately reachable, deploy and validate its own private endpoint and `privatelink.vaultcore.azure.net` DNS configuration. Do not infer Key Vault privacy from the Storage endpoint.
- Enforce storage network rules, endpoint approval, subnet/NSG/route policy, and DNS forwarding consistent with the actual topology.
- Outbound internet is a separate requirement: a private VM and Bastion do not guarantee it. Use a controlled egress design if required.

## Storage and encryption

- Require HTTPS/secure transfer and the approved TLS minimum. Disable anonymous Blob access and apply least privilege to containers.
- Configure CMK to the approved Key Vault key and user-assigned managed identity; validate Storage encryption properties and key reference, not only role assignment.
- Protect the key with approved Key Vault soft-delete, purge-protection, rotation, monitoring, and recovery settings. Restrict key administration separately from data access.
- Enable and test Blob versioning and soft delete where supported and appropriate.
- Apply a time-based immutability policy or legal hold only after records/legal approval. Confirm whether the policy is unlocked or locked and document the effect on deletion.
- Treat [lifecycle-policy.json](../policies/lifecycle-policy.json) as a reconstructed example, not an export. Review retention, tiering, deletion, previous-version/snapshot scope, minimum storage duration, and restore requirements before applying.

## Monitoring and threat detection

- Configure Storage diagnostic settings for Blob data-plane operations and send to the approved Log Analytics workspace. Verify the actual table schema (`StorageBlobLogs` is used by the provided examples).
- Configure Key Vault and Azure control-plane logs as needed. Azure Activity data alone does not provide complete Blob request auditing.
- Enable Microsoft Defender for Storage only with approved plan, budget, alert routing, and response ownership.
- Restrict workspace access and retention; logs can contain object names, caller addresses, and other sensitive operational metadata.

## Public-repository hygiene

- Keep secrets, private keys, credentials, tokens, `.env` files, SAS URLs, connection strings, tenant/subscription/account identifiers, and unredacted personal/account information out of commits and screenshots.
- Only use the clearly labeled synthetic data in `sample-data/`. Never substitute real patient or protected health information.
- Review all files and images before publishing. The current workspace had no supplied project screenshots or report. The repository's `.gitignore` excludes common local secrets/state, but it is not a substitute for manual review or secret scanning.
- If a secret is accidentally exposed, remove it from the history and rotate/revoke it immediately; deleting the visible file alone does not invalidate the credential.

## Verification checklist

See the [validation results](validation-results.md) for the status/evidence table. A production review should additionally confirm Azure Policy compliance, vulnerability management, backup/restore and incident-response procedures, key rotation, access recertification, and applicable privacy/legal controls.