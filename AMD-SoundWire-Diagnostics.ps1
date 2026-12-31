#Requires -Version 5.1
<#
.SYNOPSIS
  AMD SoundWire diagnostics for Windows 11. Version 1.0.
.DESCRIPTION
  Run from 64-bit Windows PowerShell as administrator for the full inventory.
  No driver or settings changes, audio playback, uploads or update scans.
  Writes one UTF-8 text report beside this script (fallback: temporary folder).
  Review before posting. The report includes model, OS build, driver names,
  update identifiers and timestamps, but omits instance IDs and raw log paths.
.EXAMPLE
  .\AMD-SoundWire-Diagnostics.ps1
.EXAMPLE
  .\AMD-SoundWire-Diagnostics.ps1 -ComparePower
  Three manual snapshots. Only use playback if audio is safe and stable.
#>
[CmdletBinding()]
param([switch]$ComparePower)

if ($env:OS -ne 'Windows_NT') { throw 'This script requires Windows.' }
$ErrorActionPreference = 'Stop'
$report = New-Object System.Text.StringBuilder
function Add-Line([string]$Text) {
    [void]$report.AppendLine($Text)
}
function Show-Line([string]$Text) {
    Add-Line $Text
    Write-Host $Text
}
function Add-Table($Rows, [string[]]$Columns) {
    if (!$Rows) { Add-Line 'No matching records.'; return }
    Add-Line (($Rows | Format-Table -Property $Columns -AutoSize -Wrap | Out-String -Width 180).TrimEnd())
}
function Add-Section([string]$Name, [scriptblock]$Action) {
    Add-Line ("`r`n--- $Name ---")
    try { & $Action }
    catch {
        $reason = $_.Exception.GetType().Name
        Show-Line "Incomplete: $Name ($reason). Try elevated Windows PowerShell 5.1."
    }
}
function Get-PowerLabel($Device) {
    try {
        $data = (Get-PnpDeviceProperty -InstanceId $Device.InstanceId -KeyName 'DEVPKEY_Device_PowerData').Data
        # CM_POWER_DATA: ULONG PD_Size, then DEVICE_POWER_STATE (1..4 = D0..D3).
        if ($data.Length -ge 8) {
            $value = [BitConverter]::ToUInt32([byte[]]$data,4)
            if ($value -ge 1 -and $value -le 4) { return ('D' + ($value - 1)) }
        }
    } catch { return 'Unavailable' }
    return 'Unknown'
}
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$admin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
Show-Line 'AMD SoundWire Diagnostics 1.0 | Windows 11'
Add-Line ("Local time " + (Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz') + " | Elevated $admin")
if (!$admin) { Show-Line 'Limited access. Run as administrator for Driver Store details.' }
$system = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
$os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
Add-Line "$($system.Manufacturer) $($system.Model) | $($os.Caption) $($os.Version)"
$controllerName = 'AMD SoundWire Audio Controller'
$streamName = 'AMD SoundWire Audio Streaming Device'
$devices = @()
$inventory = @()
try {
    $devices = @(Get-PnpDevice -PresentOnly | Where-Object {
        $_.FriendlyName -match 'SoundWire|Cirrus Logic|CS35L56|CS42L43|intelliGo|DolbyAPO'
    } | Sort-Object FriendlyName)
    $inventory = @(Get-CimInstance Win32_PnPSignedDriver | Where-Object {
        $_.DeviceName -match 'SoundWire|Cirrus Logic|CS35L56|CS42L43|intelliGo|DolbyAPO'
    })
} catch { Show-Line 'Device inventory incomplete. Check PnPDevice and CIM access.' }
Add-Section 'Assigned drivers and PnP status' {
    $byId = @{}
    foreach ($item in $inventory) { if ($item.DeviceID) { $byId[$item.DeviceID] = $item } }
    $rows = foreach ($dev in $devices) {
        $driver = $byId[$dev.InstanceId]
        [pscustomobject]@{
            Device=$dev.FriendlyName; Status=$dev.Status; Problem=$dev.Problem
            INF=$driver.InfName; Version=$driver.DriverVersion; Provider=$driver.DriverProviderName
        }
    }
    foreach ($name in @($controllerName,$streamName)) {
        $hits = @($rows | Where-Object Device -eq $name)
        if (!$hits.Count) { Show-Line "$name | not detected by name" }
        foreach ($row in $hits) {
            Show-Line "$name | $($row.INF) | $($row.Version) | $($row.Status)"
            if ($name -eq $controllerName -and $row.Version -eq '7.2520.1.0') {
                Show-Line 'Check controller compatibility. Speaker failures were reported on the Zenbook S 16 UM5606GA with this version.'
            }
        }
    }
    Add-Table $rows @('Device','Status','Problem','INF','Version','Provider')
    Add-Line 'Blank fields indicate unavailable data. PnP status alone cannot confirm playback.'
    Add-Line 'Case reference: UM5606GA worked with controller 1.0.3.52 and streaming 7.2520.1.2.'
    Add-Line 'This observation is model-specific. Extension packages can share the same version.'
}
Add-Section 'Power snapshots' {
    $targets = @($devices | Where-Object { $_.FriendlyName -match 'CS35L56|^AMD SoundWire Audio (Controller|Streaming (Speaker )?Device)$' })
    if (!$targets.Count) { Show-Line 'No matching devices for power sampling.'; return }
    $labels = @('Current')
    if ($ComparePower) {
        Write-Host 'No automatic playback. If you have heard loud noise, skip the playback sample with S.'
        $labels = @('Idle','Playback','After pause')
    }
    foreach ($label in $labels) {
        if ($ComparePower) {
            $answer = Read-Host "Press Enter to capture $label or type S to skip (wait 30 s for idle or pause)"
            if ($answer -eq 's') { Add-Line "$label skipped"; continue }
        }
        $when = Get-Date -Format 'HH:mm:ss'
        $sample = foreach ($dev in $targets) {
            [pscustomobject]@{Device=$dev.FriendlyName; State=(Get-PowerLabel $dev)}
        }
        $summary = ($sample | Group-Object State | ForEach-Object { "$($_.Name) x$($_.Count)" }) -join ', '
        Show-Line "$label $when | $summary"
        Add-Table $sample @('Device','State')
    }
    Add-Line 'Last reported states, sampled sequentially. D0 = working, D3 = low power. D0 does not prove audio delivery.'
}
$packages = @()
Add-Section 'Driver Store | packages available locally' {
    if (!$admin) { Add-Line 'Skipped. Administrator privileges required.'; return }
    $script:packages = @(Get-WindowsDriver -Online | Where-Object {
        $_.OriginalFileName -match '[\\/](amdsdw[^\\/]*|sdca[^\\/]*|xucsm[^\\/]*)\.inf$'
    } | Sort-Object OriginalFileName)
    $store = foreach ($pkg in $packages) {
        [pscustomobject]@{OriginalINF=(Split-Path $pkg.OriginalFileName -Leaf); PublishedINF=$pkg.Driver
            Version=$pkg.Version; Provider=$pkg.ProviderName; Class=$pkg.ClassName}
    }
    Add-Table $store @('OriginalINF','PublishedINF','Version','Provider','Class')
    Add-Line 'Published INF numbers differ between PCs. A stored package may be inactive.'
}
Add-Section 'PnPUtil matching packages | controller and main streaming device' {
    $main = @($devices | Where-Object { $_.FriendlyName -in @($controllerName,$streamName) })
    if (!$main.Count) { Add-Line 'No matching present devices.'; return }
    foreach ($dev in $main) {
        Add-Line $dev.FriendlyName
        $list = & "$env:windir\System32\pnputil.exe" /enum-devices /instanceid $dev.InstanceId /drivers
        if ($LASTEXITCODE -ne 0) { Add-Line "PnPUtil failed ($LASTEXITCODE)."; continue }
        # Parse only published INF names, independent of OS language. Never print device instance IDs.
        $names = @([regex]::Matches(($list -join ' '),'(?i)\boem\d+\.inf\b') | ForEach-Object { $_.Value } | Sort-Object -Unique)
        if (!$names.Count) { Add-Line 'No published OEM INF names found.'; continue }
        foreach ($name in $names) {
            $match = $packages | Where-Object Driver -eq $name | Select-Object -First 1
            if ($match) { Add-Line "  $name  $([IO.Path]::GetFileName($match.OriginalFileName))  $($match.Version)" }
            else { Add-Line "  $name" }
        }
    }
    Add-Line 'Includes assigned packages and possible extensions. A match does not guarantee stability.'
}
Add-Section 'Windows Update | recent AMD driver history (as returned)' {
    $searcher = (New-Object -ComObject Microsoft.Update.Session).CreateUpdateSearcher()
    $count = [Math]::Min([int]$searcher.GetTotalHistoryCount(),2000)
    if ($count -eq 0) { Add-Line 'No local history.'; return }
    $history = foreach ($entry in $searcher.QueryHistory(0,$count)) {
        if ($entry.Title -notmatch '(?i)\b(AMD|Advanced Micro Devices)\b' -or
            $entry.Title -notmatch 'SoundWire|7\.2520\.1\.|1\.0\.3\.(52|65)\b') { continue }
        $operation = switch ([int]$entry.Operation) { 1 {'Install'}; 2 {'Remove'}; default {'Other'} }
        $status = @('Not started','In progress','Success','With errors','Failed','Aborted')[[int]$entry.ResultCode]
        [pscustomobject]@{Time=$entry.Date.ToString('yyyy-MM-dd HH:mm:ss'); Action=$operation
            Result=$status; Title=$entry.Title; UpdateID=$entry.UpdateIdentity.UpdateID}
    }
    Add-Line "Searched $count recent local events. Showing up to 15. Similar version numbers can belong to other AMD components."
    Add-Table @($history | Select-Object -First 15) @('Time','Action','Result','Title','UpdateID')
}
Add-Section 'SetupAPI | controller and streaming imports' {
    $log = Join-Path $env:windir 'INF\setupapi.dev.log'
    $when = 'Unknown'
    $pending = $null
    $events = foreach ($line in [IO.File]::ReadLines($log)) {
        if ($line -match '^>>>\s+\[' -or $line -match '^<<<\s+Section end') {
            $pending = $null; $when = 'Unknown'
        }
        if ($line -match '^>>>\s+Section start\s+(.+)$') { $when = $Matches[1].Trim() }
        if ($line -match '(?i)Driver Setup Import Driver Package:\s*(.*?\\)(amdsdw[cs]\.inf)\}') {
            $folder = $Matches[1]; $inf = $Matches[2]
            $source = switch -Regex ($folder) {
                '\\SoftwareDistribution\\Download\\' {'Windows Update cache'; break}
                '\\DriverStore\\' {'Local Driver Store'; break}
                '\\AMD\\' {'AMD folder'; break}
                default {'Other local path'}
            }
            $pending = [pscustomobject]@{SectionStart=$when; INF=$inf; Source=$source; PublishedINF='Unknown'; Version='Unknown'}
            $pending
        }
        if ($pending -and $line -match '(?i)Core Driver Package Import:\s*(amdsdw[cs]\.inf_[\w]+)') {
            $key = $Matches[1]
            $pkg = $packages | Where-Object { [IO.Path]::GetFileName([IO.Path]::GetDirectoryName($_.OriginalFileName)) -eq $key } | Select-Object -First 1
            if ($pkg) { $pending.PublishedINF=$pkg.Driver; $pending.Version=$pkg.Version }
            $pending = $null
        }
    }
    Add-Table @($events | Select-Object -Last 12) @('SectionStart','INF','Source','PublishedINF','Version')
    Add-Line 'Times as logged, without time zone conversion. Import does not prove activation. Removed packages may have no version match.'
}
Add-Line 'Review this local report before sharing. No audio or update settings were changed.'
$path = $null
foreach ($dir in @($PSScriptRoot,[IO.Path]::GetTempPath())) {
    try {
        $target = Join-Path $dir "SoundWire-Report-$stamp.txt"
        $report.ToString() | Out-File -LiteralPath $target -Encoding utf8 -NoClobber
        $path = $target
        break
    } catch { continue }
}
if ($path) { Write-Host "Report saved to $path" }
else { Write-Warning 'Cannot save report. Displaying it instead.'; Write-Output $report.ToString() }
