# Deployment Guide

This guide describes a six-phase implementation sequence. It is not a record of a completed deployment. No Azure resources are created by this repository. Use a non-production subscription, confirm organizational policy and pricing, and capture redacted evidence as each phase is completed.

## Before you begin

- Confirm an approved Azure subscription, region, naming convention, and resource owner.
- Ensure the operator has permissions to create the listed resources and role assignments. Avoid using Owner or broad permanent elevation when a narrower role is sufficient.
- Select non-overlapping VNet address ranges and subnet sizes. Azure Bastion requires a dedicated `AzureBastionSubnet` (minimum `/26` for supported current configurations); consult current regional/SKU requirements before deployment.
- Agree on record retention and deletion with security, privacy, legal, and records-management stakeholders. WORM settings can prevent deletion even by administrators.
- Plan budget and SKUs for Bastion, VM, Storage, Key Vault, Log Analytics ingestion/retention, and Defender for Storage.
- Do not use production/personal health data for testing. This repository's sample records are synthetic.

## Phase 1 — Scope, resource group, and identity plan

1. Create a dedicated resource group in the selected region and apply owner, environment, data-classification, and cost-center tags.
2. Record the intended resource names, subscription/region privately, network CIDRs, diagnostic retention, and break-glass/support process.
3. Decide whether the Key Vault uses Azure RBAC (recommended for this design) or the legacy access-policy model. Do not mix authorization guidance between the models.
4. Confirm the selected region/SKUs support all required features. For Blob versioning, hierarchical namespace (Data Lake Storage) must not be enabled on configurations where versioning is unsupported.
5. Establish a change record and a rollback/restore plan before applying retention or immutability settings.

**Evidence to retain:** redacted resource-group overview, approved design/retention decision, and selected SKU/region record.

## Phase 2 — Private network and administration

1. Create the VNet and dedicated subnets for the VM, private endpoints, and Azure Bastion. Create a separate `AzureBastionSubnet`; do not place workloads in it.
2. Attach NSGs and routes according to the organization's rules. Permit only required administrative and service traffic; do not treat an NSG as a replacement for service-level authorization.
3. Deploy Azure Bastion using an appropriate supported SKU. A Bastion public IP, where required by the selected deployment model, is not a public IP on the VM.
4. Deploy a supported Windows VM into the workload subnet with **no public IP**. Use Entra ID-based VM sign-in where supported and approved; otherwise protect local credentials with the organization's credential controls.
5. Decide explicitly whether the VM needs outbound internet. Bastion provides administrative connectivity, not general VM internet egress. If updates are required, use an approved NAT Gateway, Azure Firewall, proxy, or controlled update mechanism. Do not add an unrestricted route as a troubleshooting shortcut.

**Evidence to retain:** redacted VNet/subnet, NSG/route, VM NIC showing no public IP, and Bastion connection evidence.

## Phase 3 — Storage and private endpoint / DNS

1. Create a Storage Account with secure transfer required, TLS minimum version set to the current organizational baseline, public network access disabled after private access is ready, and anonymous blob access disabled.
2. Select the required redundancy, region, performance, and Blob capabilities. Keep hierarchical namespace disabled if the required Blob versioning feature combination does not support it.
3. Create the Blob container with the intended private access level. Do not enable anonymous access.
4. Create a Blob private endpoint in the private-endpoint subnet. Approve the connection and associate the correct private DNS zone (`privatelink.blob.core.windows.net`) with the VNet. Link the zone and verify its records.
5. From the private VM, resolve the normal service FQDN (`<account>.blob.core.windows.net`) and confirm it follows the private DNS chain to the endpoint's private IP. Check for stale records, missing VNet links, custom DNS forwarder behavior, and effective routes if it does not.
6. Run [verify-connectivity.ps1](../scripts/verify-connectivity.ps1). It checks private IPv4 DNS resolution and makes an unauthenticated HTTPS request; an HTTP authorization response can still show network reachability, not data authorization.
7. If Key Vault itself must be private, add its private endpoint and `privatelink.vaultcore.azure.net` zone/link and test it independently. A storage private endpoint does not make Key Vault private.

**Evidence to retain:** redacted endpoint approval, DNS zone/link/record, private IP resolution from VM, and HTTPS result. Never publish subscription, tenant, or public account identifiers.

## Phase 4 — Key Vault, managed identity, RBAC, and CMK

1. Create a Key Vault in the intended region. Enable soft delete and purge protection as required by policy. Use Azure RBAC if that is the selected authorization model.
2. Create or import an approved encryption key following key custody and rotation standards. Do not place key material in this repository.
3. Create a **user-assigned managed identity** and record its resource ID and principal ID in the private deployment record, not in public screenshots or source files.
4. Assign **Key Vault Crypto Service Encryption User** to the identity at the narrowest supported scope (prefer the specific key when supported by the chosen configuration). The companion [Bash script](../scripts/assign-managed-identity.sh) performs a key-scoped RBAC assignment and checks prerequisites; review it and run it only in the intended subscription.
5. Associate the user-assigned identity with the Storage Account and configure CMK encryption to use the Key Vault key and that identity. Follow current Azure guidance for the selected storage redundancy, key type, networking, and trusted-service access requirements.
6. Verify the Key Vault authorization mode, identity assignment, role scope, key state, and Storage Account encryption configuration in Azure. Do not infer CMK success from a role assignment alone.
7. Document rotation, key disable/delete, recovery, and service availability procedures. A CMK outage or revoked permission can affect storage access.

**Evidence to retain:** redacted identity-to-storage association, key URI/version metadata without sensitive values, role assignment scope, and Storage Account encryption settings. Do not export private key material.

## Phase 5 — Data protection, retention, and threat protection

1. Enable Blob versioning and soft delete for blobs/containers with approved recovery windows. Confirm the configuration is supported by the account's other features.
2. Configure an immutability policy appropriate to retention requirements. Time-based retention and legal hold are distinct controls. Validate the policy in a test container first; locked policies are intentionally difficult or impossible to shorten.
3. Align immutable retention with lifecycle deletion. Lifecycle deletion cannot remove a blob while immutable retention or legal hold prevents deletion; transitions and version cleanup also need deliberate policy review.
4. Review [lifecycle-policy.json](../policies/lifecycle-policy.json). It is a reconstructed policy with Cool after 30 days, Archive after 180 days, and deletion after 2555 days since modification. Confirm legal retention, access patterns, minimum archive duration, rehydration needs, blob types/filters, and costs before applying it.
5. Enable Microsoft Defender for Storage if approved and understand the plan, scope, alerting, and cost. Configure alert routing and incident ownership.
6. Re-test read, write, version recovery, delete protection, and retention behavior only with disposable synthetic test blobs in a controlled non-production container.

**Evidence to retain:** redacted account/container protection settings, immutability policy state and lock status, lifecycle policy review, Defender plan/alerts configuration, and synthetic test outcomes.

## Phase 6 — Monitoring, validation, and handover

1. Create a Log Analytics workspace with an approved region and retention period.
2. Configure Storage diagnostic settings for the needed Blob service read/write/delete logs and metrics. Send to Log Analytics and select the resource-specific `StorageBlobLogs` table where available. Configure Key Vault and relevant control-plane diagnostics separately if needed.
3. Validate that test activity appears in Log Analytics before relying on the queries in [storage-audit.kql](../queries/storage-audit.kql). Ingestion may be delayed; confirm actual table/schema for the destination mode.
4. Complete the tests in [validation-results.md](validation-results.md), recording date, environment, expected/actual result, and redacted evidence reference.
5. Review alerts, access assignments, key rotation/recovery, backup/restore, lifecycle/immutability interactions, cost, and operational ownership.
6. Do not publish screenshots or reports until secrets and personal/account identifiers are masked. Do not claim a control passed without evidence.

## Safe teardown and change notes

Before removing any resource, confirm legal holds, immutable retention, soft-delete/recovery windows, CMK dependencies, and data-owner approval. This guide does not authorize resource deletion. Changing DNS, endpoints, key permissions, or identity assignments can interrupt access; use a reviewed change plan.