# Create dynamic PowerShell boot script
$bootScriptContent = @'
$isAzure = $false
try {
    # Test if we can reach the local Azure Metadata Service (IMDS)
    $response = Invoke-RestMethod -Headers @{"Metadata"="true"} -URI "http://169.254.169.254/metadata/instance?api-version=2021-02-01" -Method Get -TimeoutSec 2 -ErrorAction Stop
    if ($response) { $isAzure = $true }
} catch {
    $isAzure = $false
}

# Fetch real local machine details
$computerName = $env:COMPUTERNAME
$ipAddress = (Get-NetIPAddress -InterfaceAlias "Ethernet*" -AddressFamily IPv4 | Select-Object -First 1).IPAddress
if (!$ipAddress) { $ipAddress = "127.0.0.1" }

$statusText = "ONLINE (ON-PREMISES HOST)"
$statusColor = "#2ec4b6" # Clean modern teal
$borderColor = "#0078d4" # Microsoft Blue
$location = "Local Hypervisor / On-Premises"
$failoverState = "Standby (Protected)"

if ($isAzure) {
    $statusText = "ONLINE (FAILED OVER TO AZURE CLOUD)"
    $statusColor = "#e71d36" # Vibrant red/orange
    $borderColor = "#e71d36"
    $location = "Azure East US Recovery Vault"
    $failoverState = "ACTIVE FAILOVER RUNNING"
}

$htmlContent = @"
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Sandbox Intranet Portal - DEMO</title>
    <style>
        body { 
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif; 
            background-color: #f0f4f8; 
            margin: 0; 
            padding: 0;
            display: flex;
            justify-content: center;
            align-items: center;
            height: 100vh;
        }
        .card { 
            border-top: 6px solid $borderColor; 
            padding: 40px; 
            width: 550px;
            background: #ffffff; 
            border-radius: 10px; 
            box-shadow: 0 10px 25px rgba(0,0,0,0.08); 
            text-align: center;
        }
        h1 { 
            color: #1e293b; 
            margin-bottom: 5px;
            font-size: 28px;
            font-weight: 700;
        }
        .subtitle {
            color: #64748b;
            font-size: 14px;
            margin-top: 0;
            margin-bottom: 25px;
            letter-spacing: 0.5px;
            text-transform: uppercase;
        }
        .status-badge { 
            background-color: ${statusColor}15;
            color: $statusColor; 
            font-weight: bold; 
            font-size: 14px; 
            padding: 8px 16px;
            border-radius: 20px;
            display: inline-flex;
            align-items: center;
            gap: 8px;
            margin-bottom: 25px;
            border: 1px solid ${statusColor}40;
        }
        .dot {
            width: 8px;
            height: 8px;
            background-color: $statusColor;
            border-radius: 50%;
            display: inline-block;
            animation: blink 1.5s infinite;
        }
        @keyframes blink {
            0% { opacity: 0.3; }
            50% { opacity: 1; }
            100% { opacity: 0.3; }
        }
        .details-table {
            width: 100%;
            border-collapse: collapse;
            margin-top: 15px;
            text-align: left;
        }
        .details-table td {
            padding: 10px;
            border-bottom: 1px solid #e2e8f0;
            font-size: 14px;
        }
        .details-table td.label {
            font-weight: 600;
            color: #475569;
            width: 40%;
        }
        .details-table td.value {
            color: #1e293b;
            font-family: 'Consolas', monospace;
        }
        .footer {
            margin-top: 25px;
            font-size: 11px;
            color: #94a3b8;
        }
    </style>
</head>
<body>
    <div class="card">
        <h1>Sandbox Intranet Portal</h1>
        <p class="subtitle">Disaster Recovery Demonstration</p>
        
        <div class="status-badge">
            <span class="dot"></span>
            $statusText
        </div>

        <table class="details-table">
            <tr>
                <td class="label">Host System:</td>
                <td class="value">$computerName</td>
            </tr>
            <tr>
                <td class="label">IP Address:</td>
                <td class="value">$ipAddress</td>
            </tr>
            <tr>
                <td class="label">Active Location:</td>
                <td class="value">$location</td>
            </tr>
            <tr>
                <td class="label">Replication Status:</td>
                <td class="value" style="color: #0078d4; font-weight: bold;">$failoverState</td>
            </tr>
        </table>

        <div class="footer">
            Protected by Azure Site Recovery &bull; Managed via Azure Arc
        </div>
    </div>
</body>
</html>
"@

Set-Content -Path "C:\inetpub\wwwroot\index.html" -Value $htmlContent -Force
'@

# Save the boot script to the server
$scriptPath = "C:\inetpub\update-portal-status.ps1"
Set-Content -Path $scriptPath -Value $bootScriptContent

# Runs it once right now to generate the page
& $scriptPath

# Small page the health checks look for
New-Item -Path "C:\inetpub\wwwroot\health.html" -Type File -Value "OK" -Force
