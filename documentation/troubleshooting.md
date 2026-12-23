# Troubleshooting

## Private Windows VM cannot reach the internet

### Understand the expected behavior

A VM with no public IP on a private subnet does not automatically have outbound internet access. Azure Bastion provides an administrative connection path to the VM; it is **not** a general-purpose internet gateway or NAT service. A blocked direct internet connection may be an intentional consequence of the security design, not a failure.

First clarify whether the requirement is (a) private access to Storage/Key Vault, (b) Windows updates, (c) access to a package repository, or (d) general browsing. Private endpoint access should not require broad internet egress. Avoid adding a public IP or unrestricted outbound rule just to make a test succeed.

### Diagnostic sequence

1. **Check intended egress:** inspect the subnet route table and architecture decision. If internet access is not required, document that no egress is expected.
2. **Check address and routes:** from the VM, inspect `ipconfig /all` and `route print`. In Azure, review effective routes for the NIC and any forced-tunnel route to a firewall/NVA.
3. **Check NSG/firewall policy:** inspect effective NSG rules and firewall/proxy logs for the requested destination and port. Confirm return traffic and DNS are permitted by the approved design.
4. **Check DNS separately:** use `Resolve-DnsName <approved-test-host>` for an internet hostname and compare with the configured DNS forwarder. For storage, use the project connectivity script; the Storage hostname should resolve to a private endpoint IP.
5. **Check approved egress path:** if internet is required, confirm a NAT Gateway, Azure Firewall, approved proxy, or other controlled egress path is attached and healthy. Confirm the route table sends traffic through it.
6. **Check application-level proxy/TLS:** verify the VM's approved proxy settings and system time/certificate chain. Do not disable certificate validation or bypass the proxy.
7. **Validate narrowly:** use a company-approved update endpoint and a low-impact connectivity test. Record the destination, port, timestamp, source subnet, and firewall decision.

### Resolution options

- **No outbound internet intended:** leave egress blocked; validate only private endpoint DNS and HTTPS connectivity, and obtain updates through the approved management path.
- **Windows updates required:** use the organization's approved Azure Update Manager/controlled update mechanism or allow only documented update destinations through the managed egress service.
- **General or package egress required:** request an approved NAT Gateway, Azure Firewall, or proxy design with explicit destinations, logging, and cost review. A NAT Gateway provides outbound SNAT, not inbound access control or destination filtering.

Never attach a public IP to the private VM or add `0.0.0.0/0` unrestricted outbound access as a workaround without explicit security approval.

## Storage private endpoint resolves to a public address or cannot connect

- Confirm the private endpoint connection is approved and in the expected VNet/subnet.
- Confirm `privatelink.blob.core.windows.net` is linked to the VM's VNet and contains the expected record.
- Query the normal account FQDN, not only the `privatelink` hostname. Check CNAME chain, DNS forwarders, custom DNS caches, and VNet peering.
- Confirm private routes/NSGs/firewalls allow the VM-to-endpoint TCP/443 path and that public network access policy matches the design.
- Run [verify-connectivity.ps1](../scripts/verify-connectivity.ps1) from the private VM. An HTTP 401/403 can indicate the TLS endpoint was reached but does not prove authenticated authorization.

## CMK or Key Vault authorization failure

- Check Storage Account CMK configuration references the intended key and user-assigned identity.
- Confirm the identity is assigned to the Storage Account encryption configuration and has the required Key Vault crypto role at the expected scope.
- Confirm Key Vault uses the authorization model assumed by the role assignment and the key is enabled/not expired.
- Check Key Vault network controls and current Azure requirements for Storage CMK access, including trusted-service configuration where applicable.
- Review Key Vault and Storage diagnostics for denied operations. Do not grant Owner or broad key permissions as a diagnostic shortcut.

## Logs are missing from Log Analytics

- Confirm the diagnostic setting targets the correct resource, required Blob data-plane categories, and workspace.
- Check whether the destination uses resource-specific tables such as `StorageBlobLogs` or the legacy `AzureDiagnostics` mode; the sample KQL targets `StorageBlobLogs`.
- Allow for ingestion delay, run a known synthetic operation, and verify the selected time range and workspace.
- Verify workspace permissions and retention without copying sensitive object names or caller details into public issue reports.