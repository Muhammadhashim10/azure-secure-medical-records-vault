# Cost Optimisation

This is a cost-review checklist, not a price quote. Costs depend on region, SKU, redundancy, capacity, operation volume, data retrieval, log ingestion/retention, Defender plan, and uptime. Estimate with the current Azure Pricing Calculator and validate against the subscription's offers before deployment. Do not reduce security controls solely to hit a target without risk-owner approval.

## Likely cost drivers and review actions

| Component | Cost drivers | Optimisation approach / caveats |
| --- | --- | --- |
| Azure Bastion | Selected SKU, deployed hours, data processing, public IP where applicable. | Choose a supported SKU for actual features and usage; remove only after confirming it is not needed. Bastion does not supply VM internet egress. |
| Windows VM and disks | VM size, uptime, OS/data disk type and capacity, licensing. | Right-size from measured use; schedule shutdown for non-production where safe; retain required patching and monitoring. |
| Storage | Capacity, transactions, redundancy, replication, versions, soft-deleted blobs, snapshots, metadata. | Choose redundancy from recovery objectives; remove unnecessary versions only when policy/retention permits. |
| Cool / Archive tiers | Capacity and operation charges, minimum storage duration, retrieval/rehydration, early deletion. | Tier only data with suitable access patterns. Archive is offline and adds latency; validate restore workflow and total cost. |
| Lifecycle rules | Operations and retained versions/snapshots; immutability may prevent deletion. | Scope filters deliberately and simulate with synthetic data. Align deletion with legal retention and immutable holds. |
| Key Vault | Vault/key operations, key type, HSM tier, private endpoint, logging. | Select the key protection level from policy; review request volume and availability requirements before changing tiers. |
| Private endpoints and DNS | Endpoint hourly/processing charges and DNS resources. | Use only endpoints required by the security boundary; avoid redundant endpoints/zones while preserving private access. |
| Log Analytics | Ingested GB, retention, query/alert volume. | Select required categories, retention, and commitment tier from measured volume. Do not disable audit logs needed for security or compliance. |
| Defender for Storage | Plan and monitored transaction/volume pricing vary by offer and configuration. | Confirm scope, plan, data volume, and alert ownership before enabling; review actual bill after a controlled pilot. |

## Retention and lifecycle cost notes

The policy in [lifecycle-policy.json](../policies/lifecycle-policy.json) is reconstructed, not Azure-exported. It tiers eligible base blobs to Cool after 30 days, Archive after 180 days, and requests deletion after 2555 days since modification. It does not cover previous versions or snapshots. Verify how versioning and soft-delete retention contribute to billable capacity.

Azure minimum storage durations and early-deletion charges can reduce or reverse tiering savings. Archive blobs need rehydration before normal access. WORM retention can make data undeletable for the configured interval; lifecycle deletion is not a mechanism to bypass immutability. Model likely retrievals, retention/legal hold, API operations, and storage redundancy before adopting thresholds.

## Review cadence

1. Tag resources by owner, environment, workload, and cost center.
2. Establish a budget and alerts before onboarding data.
3. Review Cost Analysis monthly for the resource group, workspace ingestion, Defender, endpoints, VM, and storage.
4. Compare actual access and retrieval to tier assumptions and retention obligations.
5. Review unused resources and stale endpoints only through an approved change process.
6. Record date, region, pricing assumptions, and calculator output in a private cost record; redact billing/account identifiers before sharing.