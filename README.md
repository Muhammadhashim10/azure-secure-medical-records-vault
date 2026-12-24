# Azure Healthcare Secure Medical Records Vault

A security-focused Azure infrastructure portfolio design for storing synthetic healthcare records in private Azure Blob Storage. The architecture combines private networking, managed identity, customer-managed encryption keys (CMK), immutable retention, lifecycle management, and centralized monitoring.

> **Evidence and scope:** This repository documents a target architecture and implementation/validation procedure. A limited set of redacted project screenshots was supplied and is embedded below; those screenshots provide evidence only for the specific observations recorded in the [validation table](documentation/validation-results.md). No supplied project report (PDF) was found. Other Azure resources and controls described here are design requirements or verification steps, not claims that they are deployed or working in an Azure subscription. The lifecycle policy is reconstructed from the requested thresholds and screenshot evidence, not exported from Azure.

## Healthcare business problem

Healthcare records need confidentiality, controlled access, integrity, auditability, and retention that can be demonstrated. Publicly reachable storage, unmanaged keys, broad permissions, and unmonitored access increase exposure and complicate compliance. This reference project shows how to design a private, identity-based storage boundary and how to collect evidence that its controls behave as intended. It is an educational architecture, not a claim of regulatory certification or a substitute for a clinical system's privacy, legal, and operational reviews.

## Objectives

- Keep the Windows administration VM private and reachable through Azure Bastion rather than a public IP.
- Prefer private endpoints and private DNS for data-plane access to storage (and, where deployed, Key Vault).
- Use Microsoft Entra ID and least-privilege Azure RBAC; avoid embedded storage credentials.
- Protect storage encryption keys with Azure Key Vault and a user-assigned managed identity.
- Specify immutability, soft delete, versioning, and lifecycle controls with explicit, testable settings.
- Route relevant diagnostic logs to Log Analytics and query storage activity.
- Document validation evidence and costs without representing a proposed setting as a verified result.

## Architecture

See the standalone [Mermaid architecture source](architecture/architecture.mmd) and the [architecture design note](documentation/design-decisions.md).

```mermaid
flowchart LR
    Admin["Administrator<br/>Microsoft Entra ID + MFA"] --> Bastion["Azure Bastion<br/>Bastion subnet"]
    Bastion --> VM["Private Windows VM<br/>No public IP"]
    subgraph VNet["Virtual network"]
        Bastion
        VM
        PE["Private endpoint subnet"]
        DNS["Private DNS zones<br/>blob.core.windows.net<br/>vault.azure.net"]
        VM --> PE
        PE --> DNS
    end
    PE --> Blob["Azure Storage Account<br/>Private Blob endpoint"]
    PE -. "optional / when configured" .-> KV["Azure Key Vault<br/>Private endpoint"]
    UAMI["User-assigned managed identity"] -->|"Key Vault Crypto Service Encryption User<br/>RBAC at approved scope"| KV
    UAMI -->|"Assigned to storage encryption configuration"| Blob
    KV -->|"CMK for storage encryption"| Blob
    Blob -->|"Blob data-plane + resource logs"| LA["Log Analytics workspace"]
    Defender["Microsoft Defender for Storage"] --> Blob
    Blob -->|"Versioning, soft delete,<br/>WORM and lifecycle policy"| Records["Blob containers / synthetic records"]
```

The diagram expresses the intended design. It is not a deployment diagram generated from a live subscription. Private endpoint placement, Key Vault endpoint use, identity configuration, policy settings, and diagnostics must be confirmed against the actual deployment.

## Azure services and purpose

| Service | Intended purpose |
| --- | --- |
| Resource Group | Lifecycle and access-management boundary for project resources. |
| Virtual Network and subnets | Private address space with separate Bastion, VM, and private-endpoint subnets. |
| Azure Bastion | Browser/native client-based administrative access without assigning the VM a public IP. |
| Private Windows VM | Controlled administrative/test client for private DNS and endpoint validation. |
| Azure Storage Account (Blob) | Private storage for records, with encryption, data protection, retention, and logging settings. |
| Private Endpoint and Private DNS Zone | Private IP path and name resolution for Blob; a Key Vault endpoint/zone may also be used if configured. |
| Azure Key Vault | CMK custody and key lifecycle control; use soft delete and purge protection as required by the design. |
| User-assigned managed identity | Non-secret identity for the storage account's CMK integration. |
| Microsoft Entra ID and Azure RBAC | Authentication and least-privilege authorization for administrators and workloads. |
| Blob versioning, soft delete, and WORM immutability | Recovery from accidental change/deletion and retention against alteration/deletion during the configured period. |
| Lifecycle Management | Tier eligible blobs to Cool and Archive, then delete at the configured age. |
| Microsoft Defender for Storage | Threat detection and security alerts for covered storage activity, subject to plan and configuration. |
| Azure Monitor / Log Analytics | Central diagnostic collection, investigation, and KQL-based evidence. |

## Implementation summary — six phases

This is the recommended order, not evidence of completed deployment. Full instructions are in the [deployment guide](documentation/deployment-guide.md).

1. **Scope and prerequisites:** select region, naming, retention requirements, owner/operator roles, network ranges, and budget; confirm Azure permissions and required SKUs.
2. **Network and administration:** create the resource group, VNet and dedicated subnets; deploy Bastion and a private Windows VM with no public IP.
3. **Private data path:** create the Storage Account and Blob container, private endpoint, DNS zone/link/records, and confirm the VM resolves the service name to the endpoint IP.
4. **Identity and encryption:** create Key Vault and key, configure purge protection/soft delete and RBAC, create a user-assigned identity, grant only the required encryption role, and configure storage CMK.
5. **Data protection and threat protection:** enable versioning, soft delete, a locked or time-based WORM policy only after retention/legal review, the reconstructed lifecycle rules after policy review, and Defender for Storage as approved.
6. **Observability and validation:** route required diagnostic categories to Log Analytics, run the connectivity and KQL checks, capture redacted evidence, and record actual settings, results, and costs.

## Security mechanisms

- **Network isolation:** private VM, Bastion access path, storage private endpoint, and private DNS; validate effective routes, NSGs, and name resolution.
- **Identity:** Microsoft Entra authentication and scoped Azure RBAC; managed identity for service-to-service access instead of keys in scripts.
- **Encryption:** Azure Storage encryption with a Key Vault CMK; validate the selected key, identity, permissions, rotation, and recovery settings in the deployed configuration.
- **Integrity and retention:** blob versioning, soft delete, and time-based or legal-hold immutability, configured only against approved retention requirements.
- **Monitoring:** diagnostic settings and Log Analytics for storage data-plane activity, plus Defender for Storage when enabled and licensed.
- **Secret hygiene:** no credentials or real patient data are included. Examples are synthetic. See [security configuration](documentation/security-configuration.md).

## Validation results and evidence

The project includes redacted, point-in-time Azure screenshots. They support only the observations described below and in the [validation table](documentation/validation-results.md); they are not a fresh deployment assessment and do not establish complete configuration or continuing state. Other checks remain **Not verified**. Do not treat a screenshot of one operation as proof that every related security control is configured correctly.

## Project screenshots

All ten supplied project screenshots are included as PNGs. Personal account details, resource/account identifiers, IP addresses, hostnames, and request identifiers have been masked where present. Original timestamp-named source images remain local and are excluded from Git. The records shown are synthetic test objects; no record contents or real patient data are included.

### 01 — VM IP configuration

![Windows VM IP configuration with account name, host suffix, and addresses redacted](screenshots/01-vm-ip-configuration.png)

The screenshot shows the Windows VM's interface configuration command. Host/user identifiers and network values are redacted; it does not by itself prove the VM NIC has no public IP.

### 02 — Public access denied

![Azure Storage public-network request denied with HTTP 403 and identifiers redacted](screenshots/02-public-access-denied.png)

The Azure error reports a 403 and indicates the Storage account network settings may block public access. Session, resource, request, and client-IP values are masked. This is evidence of that denied request, not a complete review of Storage firewall configuration.

### 03 — Private endpoint connectivity

![TCP connectivity test to a private Storage endpoint with host and IP values redacted](screenshots/03-private-endpoint-connectivity.png)

The captured `Test-NetConnection` result shows TCP 443 succeeded. The endpoint name and addresses are masked; this does not test TLS, authentication, or Blob data authorization.

### 04 — Medical records upload

![Azure Blob container listing three synthetic medical record objects with account identifiers redacted](screenshots/04-medical-records-upload.png)

The container listing shows three synthetic record objects. The image demonstrates that objects were present in the container at capture time; it does not show their contents or prove a particular upload workflow.

### 05 — Immutability deletion blocked

![Azure Storage reports deletion blocked by an immutability policy; identifiers redacted](screenshots/05-immutability-deletion-blocked.png)

The portal error says the attempted deletion was not permitted because the blob was immutable due to a policy. Request and account details are masked. Policy duration, lock state, and broader scope are not visible here.

### 06 — Lifecycle management

![Lifecycle management thresholds for Cool, Archive, and deletion](screenshots/06-lifecycle-management.png)

The portal screenshot displays base-blob actions at 30 days (Cool), 180 days (Archive), and 2555 days (delete). The policy file is reconstructed; this screenshot does not establish that lifecycle execution has occurred.

### 07 — Blob recovery

![Blob list showing a previous version alongside current versions](screenshots/07-blob-recovery.png)

The list includes a previous version, which is useful for recovery. No restore operation is shown, so recovery success is not claimed.

### 08 — Blob versioning

![Blob details page showing the Versions tab with identifiers redacted](screenshots/08-blob-versioning.png)

The portal's Versions view is shown for a synthetic blob. Account identifiers are masked. This is a configuration/use observation, not a test that a previous version was restored.

### 09 — OAuth audit logs

![Log Analytics StorageBlobLogs OAuth query results with workspace and caller identifiers redacted](screenshots/09-oauth-audit-logs.png)

The captured query results show OAuth-authenticated Storage operations and status codes. Workspace name, requester object ID, and caller addresses are masked; the screenshot does not independently establish diagnostic-setting scope or ongoing log ingestion.

### 10 — Storage activity chart

![Log Analytics chart summarizing Storage Blob operations with workspace name redacted](screenshots/10-storage-activity-chart.png)

The chart visualizes Storage Blob operation counts from the displayed query. It is a point-in-time query result, not an alerting or monitoring-availability test.

## Troubleshooting

The [troubleshooting guide](documentation/troubleshooting.md) covers the private VM internet connectivity issue, including how to distinguish expected private-only access from a DNS, routing, firewall, or proxy fault. An isolated VM may not have outbound internet; Bastion is an administrative access service, not a general-purpose outbound NAT gateway.

## Sample data

The three files under [sample-data/](sample-data/) contain **fictional synthetic** records for testing format and access controls only. They are not real patient records and should never be replaced with identifiable health data in this public portfolio.

## Supporting documentation

- [Six-phase deployment guide](documentation/deployment-guide.md)
- [Architecture and design decisions](documentation/design-decisions.md)
- [Security configuration](documentation/security-configuration.md)
- [Validation results and required evidence](documentation/validation-results.md)
- [Troubleshooting](documentation/troubleshooting.md)
- [Cost optimisation](documentation/cost-optimization.md)
- [Architecture diagram source](architecture/architecture.mmd)
- [Reconstructed lifecycle policy](policies/lifecycle-policy.json)
- [Storage audit KQL queries](queries/storage-audit.kql)
- [Managed identity role assignment script](scripts/assign-managed-identity.sh)
- [Private DNS and HTTPS connectivity check](scripts/verify-connectivity.ps1)

**Full project report (PDF):** A project report PDF was found in Downloads, but it is not included in this screenshot update because it has not been reviewed and redacted for public release. Add a reviewed copy under `documentation/` before linking it here.

## Skills demonstrated

Azure network segmentation and private endpoints; Azure Bastion; private DNS; Azure Storage security and data protection; Key Vault CMK; managed identity and RBAC; Microsoft Entra ID; immutable storage and lifecycle policy design; Log Analytics and KQL; security evidence handling; cost-awareness; and clear separation of target design from verified deployment facts.
