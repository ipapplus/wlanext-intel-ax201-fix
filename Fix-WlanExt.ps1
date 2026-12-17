#Requires -RunAsAdministrator
[CmdletBinding(SupportsShouldProcess)]
param([switch]$Restore)

$ErrorActionPreference = 'Stop'
$adapters = @(Get-NetAdapter -Physical | Where-Object {
    $_.PnPDeviceID -like 'PCI\VEN_8086&DEV_51F0&SUBSYS_00748086*'
})
if ($adapters.Count -ne 1) { throw 'Expected one matching Intel AX201. Install its Wi-Fi driver first.' }
$adapter = $adapters[0]
$binding = (Get-PnpDeviceProperty -InstanceId $adapter.PnPDeviceID -KeyName DEVPKEY_Device_Driver).Data
$key = "HKLM:\SYSTEM\CurrentControlSet\Control\Class\$binding\Ndi\IHVExtensions"
$active = 'ExtensibilityDLL'
$backup = 'ExtensibilityDLL.BeforeWlanextTest'
if (-not (Test-Path -LiteralPath $key)) {
    if ($Restore) { throw 'The original registration backup was not found.' }
    Write-Output 'No IHV extension is registered for this adapter.'
    return
}
$entry = Get-Item -LiteralPath $key
$names = $entry.GetValueNames()
if ($names -contains $active -and $names -contains $backup) {
    if ($Restore) {
        Remove-ItemProperty -LiteralPath $key -Name $active
    } else {
        Remove-ItemProperty -LiteralPath $key -Name $backup
    }
    $names = (Get-Item -LiteralPath $key).GetValueNames()
}
if ($Restore) { $from = $backup; $to = $active }
else { $from = $active; $to = $backup }
if ($names -notcontains $from) {
    Write-Output 'The registration is already in the requested state.'
    return
}
if ([Environment]::ExpandEnvironmentVariables([string]$entry.GetValue($from)) -notlike "$env:SystemRoot\System32\IntelIHVRouter*.dll") {
    throw 'Unexpected extension DLL. Check the installed driver before applying this script.'
}
$originalProfile = Get-NetConnectionProfile -InterfaceIndex $adapter.ifIndex -ErrorAction SilentlyContinue
$hadInternet = $originalProfile.IPv4Connectivity -eq 'Internet' -or $originalProfile.IPv6Connectivity -eq 'Internet'
if (-not $PSCmdlet.ShouldProcess($adapter.InterfaceDescription, "Rename $from to $to and reload WLAN AutoConfig")) { return }

function Reload-Wlan {
    if ((Get-Service WlanSvc).Status -eq 'Running') { Restart-Service WlanSvc }
    else { Start-Service WlanSvc }
}

Rename-ItemProperty -LiteralPath $key -Name $from -NewName $to
try {
    Reload-Wlan
    if ($hadInternet) {
        $deadline = (Get-Date).AddSeconds(60)
        do {
            Start-Sleep -Seconds 3
            $profile = Get-NetConnectionProfile -InterfaceIndex $adapter.ifIndex -ErrorAction SilentlyContinue
            $reconnected = $profile.Name -eq $originalProfile.Name -and
                ($profile.IPv4Connectivity -eq 'Internet' -or $profile.IPv6Connectivity -eq 'Internet')
        } until ($reconnected -or (Get-Date) -ge $deadline)
        if (-not $reconnected) { throw 'The original Wi-Fi Internet connection did not return within 60 seconds.' }
    }
} catch {
    Rename-ItemProperty -LiteralPath $key -Name $to -NewName $from
    Reload-Wlan
    throw
}
Write-Output "Registration updated. Stored as: $to"
