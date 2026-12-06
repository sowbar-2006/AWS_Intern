<#
.SYNOPSIS
    Beginner-friendly Windows PowerShell connectivity verification script.
.DESCRIPTION
    Tests SSH access to Bastion, ProxyJump SSH to App-A and App-B, and
    cross-VPC ICMP ping between App-A (10.10.2.10) and App-B (10.20.1.10).
    Your private .pem key stays strictly on your Windows machine.
.EXAMPLE
    .\test-connectivity.ps1 -BastionPublicIp "13.232.100.50" -PemKeyPath "$env:USERPROFILE\.ssh\my-key.pem"
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, HelpMessage = "Public IPv4 of Bastion Host from terraform output")]
    [string]$BastionPublicIp,

    [Parameter(Mandatory = $true, HelpMessage = "Full path to your AWS .pem private key on Windows")]
    [string]$PemKeyPath,

    [Parameter(Mandatory = $false)]
    [string]$AppAPrivateIp = "10.10.2.10",

    [Parameter(Mandatory = $false)]
    [string]$AppBPrivateIp = "10.20.1.10",

    [Parameter(Mandatory = $false)]
    [string]$SshUser = "ec2-user"
)

if (-not (Test-Path $PemKeyPath)) {
    Write-Error "PEM key not found at '$PemKeyPath'. Verify the path and try again."
    exit 1
}

$ResolvedPem = (Resolve-Path $PemKeyPath).Path.Replace('\', '/')
$TempSshConfig = [System.IO.Path]::GetTempFileName()

@"
Host bastion
    HostName $BastionPublicIp
    User $SshUser
    IdentityFile "$ResolvedPem"
    IdentitiesOnly yes
    StrictHostKeyChecking accept-new
    ConnectTimeout 10

Host app-a
    HostName $AppAPrivateIp
    User $SshUser
    ProxyJump bastion
    IdentityFile "$ResolvedPem"
    IdentitiesOnly yes
    StrictHostKeyChecking accept-new
    ConnectTimeout 10

Host app-b
    HostName $AppBPrivateIp
    User $SshUser
    ProxyJump bastion
    IdentityFile "$ResolvedPem"
    IdentitiesOnly yes
    StrictHostKeyChecking accept-new
    ConnectTimeout 10
"@ | Set-Content -Path $TempSshConfig -Encoding ASCII

try {
    Write-Host "==========================================================" -ForegroundColor Cyan
    Write-Host " AWS VPC Peering Connectivity Tests (Windows PowerShell)  " -ForegroundColor Cyan
    Write-Host "==========================================================" -ForegroundColor Cyan

    # Test 1: SSH to Bastion
    Write-Host "`n[Test 1] Testing SSH from Windows -> Bastion ($BastionPublicIp)..." -ForegroundColor Yellow
    & ssh -F $TempSshConfig bastion "hostname; hostname -I"
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Test 1 failed. Check Bastion Security Group (your IP/32), IGW, and PEM permissions."
        exit 1
    }
    Write-Host "[Test 1] PASSED: Connected to Bastion." -ForegroundColor Green

    # Test 2: SSH to App-A through Bastion using ProxyJump
    Write-Host "`n[Test 2] Testing SSH from Windows -> Bastion -> App-A ($AppAPrivateIp)..." -ForegroundColor Yellow
    & ssh -F $TempSshConfig app-a "hostname; hostname -I"
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Test 2 failed. Check App-A Security Group (SSH from 10.10.1.10/32)."
        exit 1
    }
    Write-Host "[Test 2] PASSED: Connected to App-A via Bastion ProxyJump." -ForegroundColor Green

    # Test 5 (or Test 3 if peering routes disabled): Ping App-B from App-A
    Write-Host "`n[Test 3 / Test 5] Running 'ping -c 4 $AppBPrivateIp' from App-A ($AppAPrivateIp)..." -ForegroundColor Yellow
    & ssh -F $TempSshConfig app-a "ping -c 4 $AppBPrivateIp"
    if ($LASTEXITCODE -eq 0) {
        Write-Host "[Test 5] PASSED: App-A successfully pinged App-B over VPC Peering!" -ForegroundColor Green
    } else {
        Write-Host "[Result] No ping replies from App-B. (Expected in Test 3 before peering routes are added, or in Test 8 when ICMP is blocked.)" -ForegroundColor Magenta
    }

    # Test 7: SSH to App-B through Bastion using ProxyJump
    Write-Host "`n[Test 7] Testing SSH from Windows -> Bastion -> App-B ($AppBPrivateIp)..." -ForegroundColor Yellow
    & ssh -F $TempSshConfig app-b "hostname; hostname -I"
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "Test 7 failed. Check VPC peering routes (public_rt_a and private_rt_b) and App-B Security Group."
        exit 1
    }
    Write-Host "[Test 7] PASSED: Connected to App-B via Bastion ProxyJump." -ForegroundColor Green

    # Test 6: Ping App-A from App-B
    Write-Host "`n[Test 6] Running 'ping -c 4 $AppAPrivateIp' from App-B ($AppBPrivateIp)..." -ForegroundColor Yellow
    & ssh -F $TempSshConfig app-b "ping -c 4 $AppAPrivateIp"
    if ($LASTEXITCODE -eq 0) {
        Write-Host "[Test 6] PASSED: App-B successfully pinged App-A over VPC Peering!" -ForegroundColor Green
    } else {
        Write-Host "[Test 6] FAILED: App-B could not ping App-A. Check App-A ICMP Security Group rule and route tables." -ForegroundColor Red
    }

    Write-Host "`n==========================================================" -ForegroundColor Cyan
    Write-Host " Automated SSH & Ping Checks Complete.                    " -ForegroundColor Cyan
    Write-Host " For Test 8 (Security Group ICMP block demonstration),    " -ForegroundColor Cyan
    Write-Host " follow Section 8 in documentation/Implementation_Guide.md" -ForegroundColor Cyan
    Write-Host "==========================================================" -ForegroundColor Cyan
}
finally {
    if (Test-Path $TempSshConfig) {
        Remove-Item -Path $TempSshConfig -Force -ErrorAction SilentlyContinue
    }
}
