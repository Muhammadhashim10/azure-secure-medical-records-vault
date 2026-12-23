<#
.SYNOPSIS
Checks private IPv4 DNS resolution and unauthenticated HTTPS reachability for
an Azure Storage Blob endpoint and optionally an Azure Key Vault endpoint.

.DESCRIPTION
Run from the private VM (or another client on the intended network path).
An HTTP authorization response such as 401 or 403 confirms HTTP reachability,
not caller authorization. This script does not authenticate or access data.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidatePattern('^[a-z0-9]{3,24}$')]
    [string] $StorageAccountName,

    [Parameter()]
    [ValidatePattern('^[a-zA-Z0-9-]{3,24}$')]
    [string] $KeyVaultName
)

$ErrorActionPreference = 'Stop'

function Test-PrivateIPv4Address {
    param(
        [Parameter(Mandatory = $true)]
        [string] $Address
    )

    return $Address -match '^(10\.|192\.168\.|172\.(1[6-9]|2[0-9]|3[01])\.)'
}

function Test-PrivateEndpoint {
    param(
        [Parameter(Mandatory = $true)]
        [string] $HostName
    )

    Write-Host "Checking DNS for $HostName"
    $records = @(Resolve-DnsName -Name $HostName -Type A -DnsOnly -ErrorAction Stop |
        Where-Object { $_.Type -eq 'A' } |
        Select-Object -ExpandProperty IPAddress -Unique)

    if ($records.Count -eq 0) {
        throw "No IPv4 A records were returned for $HostName."
    }

    $publicAddresses = @($records | Where-Object { -not (Test-PrivateIPv4Address -Address $_) })
    if ($publicAddresses.Count -gt 0) {
        throw "DNS for $HostName returned non-private IPv4 address(es): $($publicAddresses -join ', '). Check private DNS and resolver configuration."
    }

    Write-Host "Private IPv4 address(es): $($records -join ', ')"

    foreach ($address in $records) {
        $tcp = Test-NetConnection -ComputerName $address -Port 443 -InformationLevel Quiet -WarningAction SilentlyContinue
        if (-not $tcp) {
            throw "TCP port 443 is not reachable at private endpoint address $address for $HostName."
        }
    }

    try {
        $response = Invoke-WebRequest -Uri "https://$HostName" -Method Head -TimeoutSec 15 -UseBasicParsing
        Write-Host "HTTPS response from $HostName : HTTP $([int]$response.StatusCode)"
    }
    catch {
        $statusCode = $null
        if ($_.Exception.Response -and $_.Exception.Response.StatusCode) {
            $statusCode = [int]$_.Exception.Response.StatusCode
        }

        if ($statusCode) {
            Write-Host "HTTPS response from $HostName : HTTP $statusCode (endpoint reachable; authentication/data authorization not tested)"
        }
        else {
            throw "HTTPS request to $HostName failed before an HTTP response was received: $($_.Exception.Message)"
        }
    }
}

$endpoints = @("$StorageAccountName.blob.core.windows.net")
if ($KeyVaultName) {
    $endpoints += "$KeyVaultName.vault.azure.net"
}

foreach ($endpoint in $endpoints) {
    Test-PrivateEndpoint -HostName $endpoint
}

Write-Host 'Connectivity checks completed. HTTP reachability is not proof of authorization or storage configuration.'