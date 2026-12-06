<#
.SYNOPSIS
    Checks required tools and network settings on Windows before running the lab.
.DESCRIPTION
    Verifies Terraform, AWS CLI, OpenSSH client, your current public IPv4 address,
    and optionally checks permissions on your AWS .pem private key file.
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $false)]
    [string]$PemKeyPath = ""
)

Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host " AWS VPC Peering Mini Project - Prerequisites Check  " -ForegroundColor Cyan
Write-Host "=====================================================" -ForegroundColor Cyan
Write-Host ""

# 1. Check PowerShell Version
Write-Host "[1/5] PowerShell Version:" -ForegroundColor Yellow
Write-Host "  $($PSVersionTable.PSVersion)"

# 2. Check OpenSSH Client
Write-Host "`n[2/5] Checking Windows OpenSSH Client (ssh)..." -ForegroundColor Yellow
$sshCmd = Get-Command ssh -ErrorAction SilentlyContinue
if ($sshCmd) {
    Write-Host "  OK: Found ssh at $($sshCmd.Source)" -ForegroundColor Green
    & ssh -V
} else {
    Write-Host "  MISSING: OpenSSH Client not found. Enable it in Windows Settings -> Optional Features -> OpenSSH Client." -ForegroundColor Red
}

# 3. Check Terraform
Write-Host "`n[3/5] Checking Terraform..." -ForegroundColor Yellow
$tfCmd = Get-Command terraform -ErrorAction SilentlyContinue
if ($tfCmd) {
    Write-Host "  OK: Found terraform at $($tfCmd.Source)" -ForegroundColor Green
    & terraform version
} else {
    Write-Host "  MISSING: Terraform not found. Install in PowerShell with: winget install Hashicorp.Terraform" -ForegroundColor Red
}

# 4. Check AWS CLI
Write-Host "`n[4/5] Checking AWS CLI..." -ForegroundColor Yellow
$awsCmd = Get-Command aws -ErrorAction SilentlyContinue
if ($awsCmd) {
    Write-Host "  OK: Found aws at $($awsCmd.Source)" -ForegroundColor Green
    & aws --version
} else {
    Write-Host "  MISSING: AWS CLI not found. Install in PowerShell with: winget install Amazon.AWSCLI" -ForegroundColor Red
}

# 5. Fetch Current Public IPv4 Address
Write-Host "`n[5/5] Detecting your current Public IPv4 address..." -ForegroundColor Yellow
try {
    $publicIp = (Invoke-RestMethod -Uri "https://checkip.amazonaws.com" -TimeoutSec 10).Trim()
    Write-Host "  Your current Public IPv4: $publicIp" -ForegroundColor Green
    Write-Host "  Put this in terraform.tfvars -> my_public_ip = `"$publicIp/32`"" -ForegroundColor Cyan
} catch {
    Write-Host "  WARNING: Could not detect public IP automatically. Check internet connection or visit https://checkip.amazonaws.com" -ForegroundColor Yellow
}

# Optional: Check PEM key permissions
if ($PemKeyPath -ne "") {
    Write-Host "`n[Bonus] Checking PEM Key file: $PemKeyPath" -ForegroundColor Yellow
    if (Test-Path $PemKeyPath) {
        Write-Host "  File exists. Current permissions:" -ForegroundColor Green
        & icacls $PemKeyPath
        Write-Host "  If SSH complains about permissions, run:" -ForegroundColor Cyan
        Write-Host "    icacls `"$PemKeyPath`" /inheritance:r /grant:r `"$($env:USERNAME):(R)`""
    } else {
        Write-Host "  ERROR: PEM file not found at $PemKeyPath" -ForegroundColor Red
    }
}

Write-Host "`nCheck complete." -ForegroundColor Cyan
