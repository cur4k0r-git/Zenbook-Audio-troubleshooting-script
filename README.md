# Zenbook-Audio-troubleshooting-script
AMD SoundWire Diagnostics v1.0 – Windows 11 Audio Troubleshooting Tool for ASUS Zenbook

AMD SoundWire Diagnostics v1.0
Developed during troubleshooting of an ASUS Zenbook S16 UM5606GA with AMD Ryzen AI 9 465 and Cirrus Logic SoundWire audio hardware. Syntax and report generation have been tested on live system.
A read-only PowerShell diagnostic script designed to help troubleshoot AMD SoundWire audio issues on Windows 11, particularly on ASUS Zenbook laptops equipped with Cirrus Logic audio components.
Output
The script generates a timestamped plain-text diagnostic report that can be shared with technical support or attached to a troubleshooting discussion.
Safety and privacy

What the script checks
- Active driver versions – AMD SoundWire Controller, Streaming devices, Cirrus Logic, Dolby and IntelliGo components.
- Known problematic driver detection – identifies AMD SoundWire Audio Controller version 7.2520.1.0, associated with audio failures during our testing.
- Driver Store inventory – identifies locally available alternative driver versions for potential rollback.
- Driver compatibility – lists matching driver packages for the controller and main streaming device.
- Power management – monitors reported D0–D3 power states of the controller, selected streaming devices and Cirrus Logic CS35L56 amplifiers.
- Windows Update history – retrieves relevant AMD driver installation records, timestamps and UpdateIDs.
- Driver installation source – analyzes SetupAPI logs to identify the original installation source, including Windows Update.
- Device health – checks Plug and Play device status and reported problems.

How to run the diagnostic script
Download the script and open Windows PowerShell as Administrator.

Navigate to the folder containing the downloaded script. For example:
Set-Location "$env:USERPROFILE\Downloads"

Standard diagnostics:
.\AMD-SoundWire-Diagnostics.ps1

Extended power-state diagnostics:
.\AMD-SoundWire-Diagnostics.ps1 -ComparePower

The extended mode allows you to compare power states during idle, active playback and after approximately 30 seconds of inactivity.

If PowerShell script execution is disabled
If you encounter the following error:
File cannot be loaded because running scripts is disabled on this system.

After reviewing the source code, you can run the script using a temporary execution policy override:
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\AMD-SoundWire-Diagnostics.ps1"

For extended power-state diagnostics:
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ".\AMD-SoundWire-Diagnostics.ps1" -ComparePower

This method does not permanently change your system's execution policy. The override applies only to the newly launched PowerShell process and expires when that process terminates.
Safety and privacy
- No permanent execution policy changes.
- No driver installation or removal.
- No registry modifications.
- No Windows Update configuration changes.
- No automatic audio playback.
- No telemetry or data uploads.
- No third-party modules required.

Always review downloaded PowerShell scripts before executing them, particularly when running with administrator privileges.

