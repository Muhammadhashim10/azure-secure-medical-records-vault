# Architecture and Design Decisions

## Purpose and assumptions

The design demonstrates a private access path to Blob storage for synthetic healthcare records. It assumes an Azure subscription with supported regional services and an administrative client able to authenticate to Azure. It does not define an actual clinical application, identity lifecycle, compliance certification, or patient-data workflow. Resource names, regions, retention obligations, and network ranges are intentionally not invented.

## Logical boundaries and traffic

1. An administrator authenticates with Microsoft Entra ID (MFA and privileged-access controls are expected) and connects through Azure Bastion.
2. The Windows VM has no public IP. It resolves the normal Storage Blob hostname using private DNS linked to the VNet and reaches the Storage private endpoint over the private route.
3. A user-assigned managed identity is associated with the Storage Account's CMK configuration. Storage uses the identity's narrowly scoped Key Vault authorization to access the encryption key.
4. Blob activity is routed through Storage diagnostic settings to Log Analytics. Defender for Storage provides a separate threat-detection layer when enabled and configured.
5. Data protection is layered: soft delete/versioning support recovery; WORM immutability prevents modification/deletion for the configured retention/hold; lifecycle rules manage eligible blob tiering and deletion.

The diagram is a logical model. Actual subnets, endpoint NICs, DNS records, network rules, trust settings, and diagnostics must be read from the deployment.

## Decisions and trade-offs

| Decision | Rationale | Trade-off / check |
| --- | --- | --- |
| Private VM reached through Bastion | Avoids direct inbound VM exposure and a VM public IP. | Bastion has recurring cost and does not provide VM outbound internet. |
| Private endpoint plus private DNS for Blob | Keeps the intended storage data path on private IP connectivity. | DNS forwarding/VNet links and routing become critical dependencies; private endpoint presence alone does not prove public access is disabled. |
| Optional private endpoint for Key Vault | Extends private access to key operations where required by the security boundary. | Storage CMK integration has specific Key Vault network/trusted-service requirements. Validate supported configuration rather than assuming endpoint alone is sufficient. |
| Entra ID/RBAC and managed identity | Avoids embedding account keys, passwords, or service-principal secrets. | Role scope and authorization model must be correct; identity assignment alone does not prove CMK operation. |
| Key Vault CMK | Enables customer-controlled key lifecycle and access review. | Adds availability and recovery dependencies. Key revocation/disablement can affect data availability. |
| Versioning, soft delete, and WORM | Provides distinct recovery and retention protections. | Storage/monitoring costs grow; immutable data cannot necessarily be removed to correct an error. Test policy locking carefully. |
| Lifecycle tiering | Reduces eligible long-term storage cost. | Archive retrieval has latency and charges; minimum duration, early deletion, rehydration, and immutability can constrain savings. |
| Log Analytics and Defender | Central investigation and threat signals. | Diagnostic ingestion, retention, and Defender plans can create material recurring costs. |

## Lifecycle-policy provenance

The committed policy is **reconstructed**, not an Azure-exported policy. Its requested thresholds are days since last modification for base blobs: Cool at 30 days, Archive at 180 days, and delete at 2555 days. Prefix filtering, previous versions, snapshots, and delete-marker behavior are not enabled in this minimal example. Confirm the desired population and Azure service schema before deployment.

## Security and operations constraints

- WORM retention must be approved and tested before locking; legal hold and time-based retention have different semantics.
- Blob lifecycle deletion cannot override an active immutability policy or legal hold. Ensure retention and deletion dates are coherent.
- Archive is offline storage requiring rehydration before normal reads. Not suitable for records needing immediate retrieval without a tested process.
- Azure Blob versioning feature support depends on account capabilities; verify the selected configuration, especially hierarchical namespace.
- Key Vault soft delete/purge protection and key rotation/recovery procedures are part of CMK design, not optional documentation details.
- A private endpoint does not by itself disable public network access or authorize a caller. Configure and verify both network and identity controls.
- Diagnostic settings must include the relevant data-plane categories; control-plane Azure Activity alone is not equivalent to Blob request logs.

## Evidence required to call this architecture implemented

At minimum: redacted resource inventory; VM NIC without public IP; Bastion connectivity; private endpoint approval and private DNS resolution from the VM; Storage public-network/access configuration; Key Vault RBAC and key status; storage encryption configuration naming the managed identity and CMK; actual immutability/versioning/soft-delete/lifecycle configuration; diagnostic settings and sample Log Analytics results; and a documented non-production test record. These artifacts were not supplied with this workspace.