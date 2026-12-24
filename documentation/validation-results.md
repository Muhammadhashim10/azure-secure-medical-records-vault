# Validation Results and Evidence Register

## Evidence status

**Evidence source:** ten supplied Azure screenshots dated 2026-12-23 (local screenshot timestamps), reviewed and redacted for this repository. These are snapshots, not tests rerun during repository preparation. “Screenshot evidence” means only the visible result/configuration is supported; it does not imply independent revalidation, complete configuration, or current state. Unshown settings remain “Not verified.” Refer to numbered screenshots under `screenshots/`.

| Control / test | Expected result | Current status | Evidence required to mark verified |
| --- | --- | --- | --- |
| VM exposure | VM NIC has no public IP; Bastion provides the approved administrative path. | Screenshot `01` shows Windows interface configuration, but the addresses are masked and no NIC/Bastion configuration is visible. No public-IP status is not verified. | Redacted VM NIC and Bastion connection record. |
| Storage private access | VM resolves the Blob FQDN to the Storage private endpoint address and can establish TCP 443; TLS/HTTPS and authorization are checked separately. | Screenshot `03` shows `Test-NetConnection` succeeded on TCP 443. Host/IP values are masked; DNS zone/link, endpoint approval, TLS/HTTPS, and current state are not independently verified. | Output from `verify-connectivity.ps1`, private endpoint approval and DNS link/record. |
| Public network restriction | Storage public network access is disabled or a documented exception is active. | Screenshot `02` shows a 403 request denied with an Azure message that network settings may block public access. This does not establish the full current Storage firewall configuration. | Redacted Storage networking configuration. |
| Identity and CMK | Storage encryption uses the intended Key Vault key and user-assigned identity; identity has required scoped permission. | Not verified | Storage encryption config, identity association, key status, and role scope (redacted). |
| Blob upload | Synthetic record objects are present in the Blob container. | Screenshot `04` shows three synthetic object names in a container listing. Object contents and the upload workflow are not shown. | Redacted upload operation/result and approved synthetic test record. |
| Blob recovery settings | Versioning and soft delete have approved settings and pass synthetic recovery test. | Screenshots `07` and `08` show a previous-version entry and the Versions view. No restore test or soft-delete settings are evidenced. | Account settings and test record for a disposable synthetic blob. |
| WORM retention | Correct policy/hold is active and prevents prohibited change/deletion for expected retention. | Screenshot `05` reports a delete was blocked because the blob was immutable due to a policy. Policy duration, scope, lock state, and current configuration are not verified. | Container policy/lock state and controlled test evidence; redact identifiers. |
| Lifecycle policy | Actual deployed filters/actions match approved retention, and eligible test data transitions/deletes as expected. | Screenshot `06` displays Cool/Archive/delete thresholds of 30/180/2555 days. Policy execution and full scope are not verified; committed JSON is reconstructed, not an Azure export. | Azure-exported policy or portal configuration and controlled test record. |
| Defender for Storage | Approved plan is active and alert routing is configured. | Not verified | Plan state and redacted alert/configuration evidence. |
| Storage audit logs | Data-plane logs arrive in Log Analytics and the provided queries return expected test events. | Screenshot `09` shows `StorageBlobLogs` OAuth query rows and screenshot `10` shows an operation-count chart. Workspace/diagnostic configuration, query provenance, and continuing ingestion are not independently verified. | Diagnostic setting plus query/time range and redacted result. |
| Key Vault and control-plane logging | Required diagnostic categories are routed and queryable. | Not verified | Diagnostic settings and redacted query result. |
| Cost | Resource and telemetry run-rate has been reviewed against budget. | Not verified | Azure cost estimate/analysis with billing identifiers removed. |

## Recording a test

For every test, record the date/time and timezone, environment (non-sensitive label), resource type, test action, expected result, observed result, pass/fail, and a reference to redacted evidence. Do not include secret values, patient records, access tokens, public IPs, or tenant/subscription IDs in this public file. If a test cannot be run, preserve `Not verified` and explain the blocker.

## Reconstructed settings versus exported evidence

`policies/lifecycle-policy.json` specifies the requested Cool/Archive/delete thresholds as a reconstructed policy informed by screenshot `06`. It is not an Azure export and is not evidence of deployment/execution. Replace or supplement it only with an actual reviewed Azure export if one becomes available, preserving the provenance label.