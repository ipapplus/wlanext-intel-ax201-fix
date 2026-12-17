#Requires -RunAsAdministrator
[CmdletBinding(SupportsShouldProcess)]
param([switch]$Restore)

$ErrorActionPreference = 'Stop'
$active = 'ExtensibilityDLL'
$backup = 'ExtensibilityDLL.BeforeWlanextTest'
if ($Restore) { $from = $backup; $to = $active }
else { $from = $active; $to = $backup }

$targets = @()
foreach ($adapter in @(Get-NetAdapter -Physical | Where-Object {
    $_.PnPDeviceID -like 'PCI\VEN_8086*' -and $_.InterfaceDescription -match 'Wi-Fi|Wireless|AX\d'
})) {
    $binding = (Get-PnpDeviceProperty -InstanceId $adapter.PnPDeviceID -KeyName DEVPKEY_Device_Driver).Data
    if (-not $binding) { continue }
    $key = "HKLM:\SYSTEM\CurrentControlSet\Control\Class\$binding\Ndi\IHVExtensions"
    if (-not (Test-Path -LiteralPath $key)) { continue }
    $entry = Get-Item -LiteralPath $key
    $names = $entry.GetValueNames()
    $valueName = if ($names -contains $from) { $from } elseif ($names -contains $to) { $to } else { $null }
    if (-not $valueName) { continue }
    $dll = [Environment]::ExpandEnvironmentVariables([string]$entry.GetValue($valueName))
    if ($dll -notlike "$env:SystemRoot\System32\IntelIHVRouter*.dll") { continue }
    $targets += [pscustomobject]@{ Adapter = $adapter; Key = $key }
}
if ($targets.Count -eq 0) {
    if ($Restore) { throw 'No Intel Wi-Fi adapter with a saved registration backup was found.' }
    Write-Output 'No Intel Wi-Fi adapter with the IHV extension registered was found.'
    return
}

function Reload-Wlan {
    if ((Get-Service WlanSvc).Status -eq 'Running') { Restart-Service WlanSvc }
    else { Start-Service WlanSvc }
}

$changed = @()
foreach ($target in $targets) {
    $adapter = $target.Adapter
    $key = $target.Key
    $names = (Get-Item -LiteralPath $key).GetValueNames()
    if ($names -contains $active -and $names -contains $backup) {
        if (-not $PSCmdlet.ShouldProcess($adapter.InterfaceDescription, "Remove stale $to entry")) { continue }
        Remove-ItemProperty -LiteralPath $key -Name $to
        $names = (Get-Item -LiteralPath $key).GetValueNames()
    }
    if ($names -notcontains $from) {
        Write-Output "$($adapter.InterfaceDescription): already in the requested state."
        continue
    }
    if (-not $PSCmdlet.ShouldProcess($adapter.InterfaceDescription, "Rename $from to $to")) { continue }
    Rename-ItemProperty -LiteralPath $key -Name $from -NewName $to
    $changed += $target
    Write-Output "$($adapter.InterfaceDescription): registration updated. Stored as: $to"
}
if ($changed.Count -eq 0) { return }

$connected = @($changed | ForEach-Object {
    $profile = Get-NetConnectionProfile -InterfaceIndex $_.Adapter.ifIndex -ErrorAction SilentlyContinue
    if ($profile.IPv4Connectivity -eq 'Internet' -or $profile.IPv6Connectivity -eq 'Internet') {
        [pscustomobject]@{ Adapter = $_.Adapter; Profile = $profile }
    }
})
try {
    Reload-Wlan
    foreach ($item in $connected) {
        $deadline = (Get-Date).AddSeconds(60)
        do {
            Start-Sleep -Seconds 3
            $profile = Get-NetConnectionProfile -InterfaceIndex $item.Adapter.ifIndex -ErrorAction SilentlyContinue
            $reconnected = $profile.Name -eq $item.Profile.Name -and
                ($profile.IPv4Connectivity -eq 'Internet' -or $profile.IPv6Connectivity -eq 'Internet')
        } until ($reconnected -or (Get-Date) -ge $deadline)
        if (-not $reconnected) { throw "The Wi-Fi Internet connection on $($item.Adapter.InterfaceDescription) did not return within 60 seconds." }
    }
} catch {
    foreach ($target in $changed) {
        Rename-ItemProperty -LiteralPath $target.Key -Name $to -NewName $from
    }
    Reload-Wlan
    throw
}
