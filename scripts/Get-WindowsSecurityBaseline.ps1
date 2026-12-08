<#
.SYNOPSIS
    Read-only review of selected Windows security settings.

.DESCRIPTION
    Collects basic system information and selected security configuration
    status, then classifies each control as OK, INFO, REVIEW, ATTENTION or
    UNAVAILABLE. This script does not change system settings.

    Privacy: the report does not include the computer name, account names,
    SIDs or e-mail addresses. Accounts are labelled generically.

.NOTES
    Run only on a computer you own or are authorized to administer.
    BitLocker and Secure Boot checks require an elevated (administrator)
    PowerShell session. Results are a point-in-time snapshot.
#>

# "Stop" makes failed checks raise errors so they are reported as UNAVAILABLE
# instead of silently producing empty or misleading values.
$ErrorActionPreference = "Stop"

$scriptDirectory = Split-Path -Parent $MyInvocation.MyCommand.Path
$repoDirectory = Split-Path -Parent $scriptDirectory
$reportsDirectory = Join-Path $repoDirectory "reports"

if (-not (Test-Path $reportsDirectory)) {
    New-Item -ItemType Directory -Path $reportsDirectory | Out-Null
}

$timestamp = Get-Date -Format "yyyyMMdd-HHmmss"
$reportPath = Join-Path $reportsDirectory "security-baseline-$timestamp.txt"

$reportLines = New-Object System.Collections.Generic.List[string]
$findings = New-Object System.Collections.Generic.List[object]

function Add-ReportLine {
    param([string]$Text = "")
    $reportLines.Add($Text)
    Write-Host $Text
}

function Add-Finding {
    param(
        [string]$Control,
        [ValidateSet("OK", "INFO", "REVIEW", "ATTENTION", "UNAVAILABLE")]
        [string]$Status,
        [string]$Summary,
        [string]$Recommendation = ""
    )
    $findings.Add([pscustomobject]@{
        Control        = $Control
        Status         = $Status
        Summary        = $Summary
        Recommendation = $Recommendation
    })
}

$isElevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)

$unavailableReason = if ($isElevated) {
    "feature not supported on this edition/hardware, or the query failed"
} else {
    "requires an elevated (administrator) session"
}

if (-not $isElevated) {
    Write-Warning "Not running as administrator. BitLocker and Secure Boot checks will likely be UNAVAILABLE."
}

Add-ReportLine "WINDOWS SECURITY BASELINE AUDIT"
Add-ReportLine "Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Add-ReportLine "Scope: Read-only local configuration review"
Add-ReportLine ""

# ---------------------------------------------------------------- SYSTEM
Add-ReportLine "=== SYSTEM INFORMATION ==="
$osInfo = Get-CimInstance -ClassName Win32_OperatingSystem
Add-ReportLine "Operating system: $($osInfo.Caption)"
Add-ReportLine "Build: $($osInfo.Version)"
Add-ReportLine "PowerShell version: $($PSVersionTable.PSVersion)"
Add-ReportLine "Elevated session: $isElevated"
Add-ReportLine ""

# -------------------------------------------------------------- DEFENDER
Add-ReportLine "=== MICROSOFT DEFENDER ==="
$otherAv = @()
try {
    $otherAv = @(Get-CimInstance -Namespace "root/SecurityCenter2" -ClassName AntivirusProduct |
        Where-Object { $_.displayName -notlike "Windows Defender*" } |
        ForEach-Object { $_.displayName })
}
catch { }

try {
    $mp = Get-MpComputerStatus
    if ($null -eq $mp) { throw "No data returned" }

    Add-ReportLine "AntivirusEnabled=$($mp.AntivirusEnabled); RealTimeProtectionEnabled=$($mp.RealTimeProtectionEnabled); AMServiceEnabled=$($mp.AMServiceEnabled)"
    if ($otherAv.Count -gt 0) {
        Add-ReportLine "Other antivirus registered in Windows Security Center: $($otherAv -join ', ')"
    }
    else {
        Add-ReportLine "Other antivirus registered in Windows Security Center: none detected"
    }

    if ($mp.AntivirusEnabled -eq $true -and $mp.RealTimeProtectionEnabled -eq $true) {
        Add-Finding "Microsoft Defender" "OK" "Defender antivirus and real-time protection are enabled."
    }
    elseif ($otherAv.Count -gt 0) {
        Add-Finding "Microsoft Defender" "INFO" "Defender is not active; another antivirus is registered ($($otherAv -join ', ')). No protection gap confirmed, but the other product's real state was not independently verified." "Confirm in the other product that real-time protection and updates are enabled."
    }
    else {
        Add-Finding "Microsoft Defender" "ATTENTION" "Defender is not active and no other antivirus was detected." "Enable Defender or install and enable another antivirus."
    }
}
catch {
    Add-ReportLine "Unavailable ($unavailableReason)"
    Add-Finding "Microsoft Defender" "UNAVAILABLE" "Could not read Defender status."
}
Add-ReportLine ""

# -------------------------------------------------------------- FIREWALL
Add-ReportLine "=== WINDOWS FIREWALL ==="
try {
    $profiles = @(Get-NetFirewallProfile)
    if ($profiles.Count -eq 0) { throw "No profiles returned" }

    foreach ($p in $profiles) {
        Add-ReportLine "$($p.Name) profile: Enabled=$($p.Enabled); DefaultInboundAction=$($p.DefaultInboundAction)"
    }

    $disabled = @($profiles | Where-Object { -not $_.Enabled })
    $inboundAllow = @($profiles | Where-Object { "$($_.DefaultInboundAction)" -eq "Allow" })

    if ($disabled.Count -gt 0) {
        Add-Finding "Windows Firewall" "ATTENTION" "Firewall is disabled on: $(($disabled | ForEach-Object { $_.Name }) -join ', ')." "Enable the firewall on all profiles."
    }
    elseif ($inboundAllow.Count -gt 0) {
        Add-Finding "Windows Firewall" "REVIEW" "Firewall is enabled, but default inbound action is Allow on: $(($inboundAllow | ForEach-Object { $_.Name }) -join ', ')." "Set default inbound action to Block unless there is a documented need."
    }
    else {
        Add-Finding "Windows Firewall" "OK" "Firewall is enabled on all profiles. Default inbound action is Block or NotConfigured (the Windows default, which blocks unsolicited inbound connections)."
    }
}
catch {
    Add-ReportLine "Unavailable ($unavailableReason)"
    Add-Finding "Windows Firewall" "UNAVAILABLE" "Could not read firewall profiles."
}
Add-ReportLine ""

# ------------------------------------------------------------- BITLOCKER
Add-ReportLine "=== BITLOCKER ==="
try {
    $volumes = @(Get-BitLockerVolume)
    if ($volumes.Count -eq 0) { throw "No volumes returned" }

    foreach ($v in $volumes) {
        Add-ReportLine "Volume $($v.MountPoint) ProtectionStatus=$($v.ProtectionStatus); VolumeStatus=$($v.VolumeStatus)"
    }

    $unprotected = @($volumes | Where-Object { "$($_.ProtectionStatus)" -ne "On" })
    if ($unprotected.Count -gt 0) {
        Add-Finding "BitLocker" "ATTENTION" "Disk encryption protection is not on for: $(($unprotected | ForEach-Object { $_.MountPoint }) -join ', '). Data on a lost or stolen device could be read without a password." "Enable BitLocker or Device Encryption if the edition and hardware support it; otherwise document the risk."
    }
    else {
        Add-Finding "BitLocker" "OK" "Protection is on for all volumes."
    }
}
catch {
    Add-ReportLine "Unavailable ($unavailableReason)"
    Add-Finding "BitLocker" "UNAVAILABLE" "Could not read BitLocker status; encryption state is unknown."
}
Add-ReportLine ""

# ----------------------------------------------------------- SECURE BOOT
Add-ReportLine "=== SECURE BOOT ==="
try {
    $secureBoot = Confirm-SecureBootUEFI
    Add-ReportLine "SecureBootEnabled=$secureBoot"

    if ($secureBoot -eq $true) {
        Add-Finding "Secure Boot" "OK" "Secure Boot is enabled."
    }
    else {
        Add-Finding "Secure Boot" "ATTENTION" "Secure Boot is disabled." "Enable Secure Boot in UEFI firmware settings."
    }
}
catch {
    Add-ReportLine "Unavailable ($unavailableReason; also fails on legacy BIOS systems)"
    Add-Finding "Secure Boot" "UNAVAILABLE" "Could not determine Secure Boot state."
}
Add-ReportLine ""

# ------------------------------------------------------ LOCAL ADMINISTRATORS
Add-ReportLine "=== LOCAL ADMINISTRATORS ==="
try {
    $members = @(Get-LocalGroupMember -Group "Administrators")
    $currentSid = [Security.Principal.WindowsIdentity]::GetCurrent().User.Value

    $accountNumber = 0
    $enabledAdmins = 0
    $builtinEnabled = $false
    $currentUserIsAdmin = $false

    foreach ($m in $members) {
        $sid = $m.SID.Value
        $isBuiltin = ($sid -match "-500$")
        $isCurrent = ($sid -eq $currentSid)

        $enabled = "Unknown"
        $source = "Unknown"
        if ("$($m.ObjectClass)" -eq "User") {
            try {
                $u = Get-LocalUser -SID $m.SID
                $enabled = $u.Enabled
                $source = $u.PrincipalSource
            }
            catch { }
        }

        if ($isBuiltin) {
            $label = "Built-in Administrator"
            if ($enabled -eq $true) { $builtinEnabled = $true }
        }
        else {
            $accountNumber++
            $label = "Account $accountNumber"
            if ("$($m.ObjectClass)" -eq "User" -and $enabled -eq $true) {
                $enabledAdmins++
                if ($isCurrent) { $currentUserIsAdmin = $true }
            }
        }

        $currentMark = if ($isCurrent) { "; runs this audit" } else { "" }
        Add-ReportLine "$label [$($m.ObjectClass)]: Enabled=$enabled; Source=$source$currentMark"
    }

    if ($builtinEnabled) {
        Add-Finding "Local Administrators" "ATTENTION" "The built-in Administrator account is enabled." "Disable it unless there is a documented need."
    }
    elseif ($enabledAdmins -gt 1) {
        $extra = if ($currentUserIsAdmin) { " The account used for this audit is one of them." } else { "" }
        Add-Finding "Local Administrators" "REVIEW" "$enabledAdmins enabled user accounts have administrator rights.$extra" "Keep the minimum number of administrators; use a standard account for daily work and an administrator account only when needed."
    }
    elseif ($enabledAdmins -eq 1 -and $currentUserIsAdmin) {
        Add-Finding "Local Administrators" "INFO" "The account used for this audit has administrator rights." "Consider a standard account for daily use."
    }
    else {
        Add-Finding "Local Administrators" "OK" "No unexpected administrator accounts detected."
    }
}
catch {
    Add-ReportLine "Unavailable (could not read the Administrators group)"
    Add-Finding "Local Administrators" "UNAVAILABLE" "Could not read the Administrators group."
}
Add-ReportLine ""

# -------------------------------------------------------------- FINDINGS
Add-ReportLine "=== FINDINGS SUMMARY ==="
foreach ($f in $findings) {
    Add-ReportLine "[$($f.Status)] $($f.Control): $($f.Summary)"
    if ($f.Recommendation) {
        Add-ReportLine "    Recommendation: $($f.Recommendation)"
    }
}
Add-ReportLine ""

# ----------------------------------------------------------- REVIEW NOTES
Add-ReportLine "=== REVIEW NOTES ==="
Add-ReportLine "This report is informational and does not certify that the computer is secure."
Add-ReportLine "It is a point-in-time snapshot of five controls; it does not assess patching, user behavior or network exposure."
Add-ReportLine "The state of third-party antivirus products is not independently verified."
Add-ReportLine "Review each setting in context and verify unexpected results manually."
Add-ReportLine "The report omits computer and account names, but review it before sharing publicly."

$reportLines | Set-Content -Path $reportPath -Encoding UTF8

Write-Host ""
Write-Host "Audit complete. Report saved in the 'reports' folder as: $(Split-Path -Leaf $reportPath)"
