Start-Transcript -Path "C:\ASR-Recover.log" -Append

Write-Host "=== ASR Recovery Started ==="

# Wait for Windows to fully finish booting
Start-Sleep -Seconds 60
$VHDPath = "C:\Spoof.vhdx"

try {

  # Mount VHD if X: does not exist
  if (-not (Test-Path "X:\")) {
    Write-Host "X: drive missing. Mounting VHD..."
    Mount-DiskImage -ImagePath $VHDPath -ErrorAction Stop
    Start-Sleep -Seconds 15
  }

  # Create required ASR folders
  @(
    "X:\PSCache",
    "X:\PSTelemetry",
    "X:\Software",
    "X:\Software\Agents",
    "X:\Software\PullClients",
    "X:\Software\PushClients"
  ) | ForEach-Object {
    if (-not (Test-Path $_)) {
      Write-Host "Creating $_"
    }
    New-Item -ItemType Directory -Path $_ -Force | Out-Null
  }
  Write-Host "Starting ASR services..."

  $Services = @(
    "cxprocessserver",
    "ProcessServer",
    "ProcessServerMonitor",
    "rcmproxyagent",
    "rcmreplicationagent",
    "rcmreprotectagent",
    "pushinstallagent",
    "MarsAgent"
  )
  foreach ($Service in $Services) {

    try {
      Start-Service $Service -ErrorAction SilentlyContinue
    }
    catch {
      Write-Host "Could not start $Service"
    }
  }
  Start-Sleep -Seconds 15
  Write-Host ""

  Write-Host "=== Service Status ==="
  Get-Service $Services |
    Format-Table Status,Name -AutoSize
  Write-Host ""

  Write-Host "=== X Drive Status ==="
  Get-PSDrive X |
    Format-Table Name,Used,Free -AutoSize
}
catch {
  Write-Host ""
  Write-Host "ERROR OCCURRED:" -ForegroundColor Red
  Write-Host $_.Exception.Message -ForegroundColor Red
}
Write-Host ""

Write-Host "=== ASR Recovery Finished ==="
Stop-Transcript
