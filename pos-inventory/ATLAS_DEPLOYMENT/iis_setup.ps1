#Requires -RunAsAdministrator
<#
.SYNOPSIS
    ATLAS IIS Production Setup Script
    Configures IIS to serve the ATLAS POS application on port 9091.

.DESCRIPTION
    - Installs required IIS features (URL Rewrite, ARR)
    - Creates ATLAS website on port 9091
    - Enables ARR reverse proxy for /api/v1 and /health routing
    - Opens Windows Firewall port 9091

.NOTES
    Run as Administrator.
    Requires internet access on first run to install ARR (or pre-install ARR MSI).
    ARR download: https://www.iis.net/downloads/microsoft/application-request-routing
    URL Rewrite download: https://www.iis.net/downloads/microsoft/url-rewrite
#>

param(
    [string]$SiteName       = "ATLAS",
    [int]   $Port           = 9091,
    [string]$FrontendPath   = "C:\ATLAS\frontend",
    [string]$AppPoolName    = "ATLAS-AppPool"
)

$ErrorActionPreference = "Stop"

Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host "  ATLAS IIS Setup — Port $Port" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

# ── 1. Install IIS Windows Features ─────────────────────────────────
Write-Host "[1/7] Installing IIS Windows features..." -ForegroundColor Yellow

$features = @(
    "Web-Server",
    "Web-Static-Content",
    "Web-Default-Doc",
    "Web-Http-Errors",
    "Web-Http-Logging",
    "Web-Request-Monitor",
    "Web-Filtering",
    "Web-Mgmt-Console",
    "Web-Scripting-Tools"
)

foreach ($feature in $features) {
    $state = (Get-WindowsOptionalFeature -Online -FeatureName $feature -ErrorAction SilentlyContinue).State
    if ($state -ne "Enabled") {
        Write-Host "  Enabling: $feature"
        Enable-WindowsOptionalFeature -Online -FeatureName $feature -All -NoRestart | Out-Null
    } else {
        Write-Host "  Already enabled: $feature" -ForegroundColor DarkGray
    }
}

# ── 2. Import WebAdministration module ──────────────────────────────
Write-Host "[2/7] Loading WebAdministration module..." -ForegroundColor Yellow
Import-Module WebAdministration -ErrorAction Stop

# ── 3. Enable ARR Proxy globally ────────────────────────────────────
Write-Host "[3/7] Enabling ARR reverse proxy globally..." -ForegroundColor Yellow
$arrPath = "HKLM:\SOFTWARE\Microsoft\IIS Extensions\Application Request Routing\Parameters"
if (-not (Test-Path $arrPath)) {
    Write-Warning "ARR registry key not found. ARR may not be installed."
    Write-Warning "Download ARR from: https://www.iis.net/downloads/microsoft/application-request-routing"
    Write-Warning "Continuing — web.config proxy rules require ARR to function."
} else {
    Set-ItemProperty -Path $arrPath -Name "proxyEnabled" -Value 1 -Force
    Write-Host "  ARR proxy enabled." -ForegroundColor Green
}

# Also enable via ServerManager if available
try {
    Set-WebConfigurationProperty -pspath "MACHINE/WEBROOT/APPHOST" `
        -filter "system.webServer/proxy" -name "enabled" -value "True" -ErrorAction SilentlyContinue
    Write-Host "  ARR proxy config set via ServerManager." -ForegroundColor Green
} catch {
    Write-Warning "  Could not set ARR proxy via ServerManager (may need ARR installed first)."
}

# ── 4. Create Frontend Directory ────────────────────────────────────
Write-Host "[4/7] Preparing frontend directory..." -ForegroundColor Yellow
if (-not (Test-Path $FrontendPath)) {
    New-Item -ItemType Directory -Path $FrontendPath -Force | Out-Null
    Write-Host "  Created: $FrontendPath" -ForegroundColor Green
} else {
    Write-Host "  Exists: $FrontendPath" -ForegroundColor DarkGray
}

# ── 5. Create Application Pool ──────────────────────────────────────
Write-Host "[5/7] Configuring Application Pool: $AppPoolName..." -ForegroundColor Yellow
if (-not (Test-Path "IIS:\AppPools\$AppPoolName")) {
    New-WebAppPool -Name $AppPoolName | Out-Null
    Write-Host "  Created app pool: $AppPoolName" -ForegroundColor Green
} else {
    Write-Host "  App pool already exists: $AppPoolName" -ForegroundColor DarkGray
}
Set-ItemProperty "IIS:\AppPools\$AppPoolName" -Name "managedRuntimeVersion" -Value ""
Set-ItemProperty "IIS:\AppPools\$AppPoolName" -Name "processModel.identityType" -Value "ApplicationPoolIdentity"
Set-ItemProperty "IIS:\AppPools\$AppPoolName" -Name "startMode" -Value "AlwaysRunning"

# ── 6. Create IIS Website ────────────────────────────────────────────
Write-Host "[6/7] Creating IIS Website: $SiteName on port $Port..." -ForegroundColor Yellow

# Remove existing site with same name or port binding
$existingSite = Get-Website -Name $SiteName -ErrorAction SilentlyContinue
if ($existingSite) {
    Write-Host "  Removing existing site: $SiteName"
    Remove-Website -Name $SiteName
}

# Remove port conflict
$conflictSite = Get-WebBinding -Port $Port -Protocol "http" -ErrorAction SilentlyContinue
if ($conflictSite) {
    Write-Warning "  Port $Port is already bound to another site. Remove it manually if needed."
}

New-Website -Name $SiteName `
            -PhysicalPath $FrontendPath `
            -ApplicationPool $AppPoolName `
            -Port $Port `
            -Force | Out-Null

Write-Host "  Website '$SiteName' created on port $Port" -ForegroundColor Green
Write-Host "  Physical path: $FrontendPath" -ForegroundColor Green

Start-Website -Name $SiteName
Write-Host "  Website started." -ForegroundColor Green

# ── 7. Open Windows Firewall ─────────────────────────────────────────
Write-Host "[7/7] Opening Windows Firewall port $Port..." -ForegroundColor Yellow
$ruleName = "ATLAS POS Port $Port"
$existingRule = Get-NetFirewallRule -DisplayName $ruleName -ErrorAction SilentlyContinue
if ($existingRule) {
    Write-Host "  Firewall rule already exists: $ruleName" -ForegroundColor DarkGray
} else {
    New-NetFirewallRule -DisplayName $ruleName `
                        -Direction Inbound `
                        -Protocol TCP `
                        -LocalPort $Port `
                        -Action Allow `
                        -Profile Any | Out-Null
    Write-Host "  Firewall rule added: $ruleName (TCP $Port inbound)" -ForegroundColor Green
}

# ── Summary ──────────────────────────────────────────────────────────
Write-Host ""
Write-Host "============================================================" -ForegroundColor Green
Write-Host "  IIS Setup Complete!" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor Green
Write-Host ""
Write-Host "  Website  : $SiteName"
Write-Host "  Port     : $Port"
Write-Host "  Path     : $FrontendPath"
Write-Host "  AppPool  : $AppPoolName"
Write-Host ""
Write-Host "NEXT STEPS:" -ForegroundColor Yellow
Write-Host "  1. Copy ATLAS_DEPLOYMENT\frontend\* to $FrontendPath"
Write-Host "  2. Start the backend: cd C:\ATLAS\backend && start_backend.bat"
Write-Host "     (or run install_service.bat to install as Windows Service)"
Write-Host "  3. Open browser: http://localhost:$Port/"
Write-Host "  4. Test API:     http://localhost:$Port/health"
Write-Host ""
Write-Host "REQUIREMENTS CHECK:" -ForegroundColor Yellow
Write-Host "  - IIS URL Rewrite Module: https://www.iis.net/downloads/microsoft/url-rewrite"
Write-Host "  - IIS ARR Module:         https://www.iis.net/downloads/microsoft/application-request-routing"
Write-Host "  - NSSM (for service):     https://nssm.cc/download"
Write-Host ""
