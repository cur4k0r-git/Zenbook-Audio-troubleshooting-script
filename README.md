# Zenbook-Audio-troubleshooting-script
AMD SoundWire Diagnostics v1.0 – Windows 11 Audio Troubleshooting Tool for ASUS Zenbook

AMD SoundWire Diagnostics v1.0
A read-only PowerShell diagnostic script designed to help troubleshoot AMD SoundWire audio issues on Windows 11, particularly on ASUS Zenbook laptops equipped with Cirrus Logic audio components.

What the script checks
- Active driver versions – AMD SoundWire Controller, Streaming devices, Cirrus Logic, Dolby and IntelliGo components.
- Known problematic driver detection – identifies AMD SoundWire Audio Controller version 7.2520.1.0, associated with audio failures during our testing.
- Driver Store inventory – identifies locally available alternative driver versions for potential rollback.
- Driver compatibility – lists matching driver packages for the controller and main streaming device.
- Power management – monitors reported D0–D3 power states of the controller, selected streaming devices and Cirrus Logic CS35L56 amplifiers.
- Windows Update history – retrieves relevant AMD driver installation records, timestamps and UpdateIDs.
- Driver installation source – analyzes SetupAPI logs to identify the original installation source, including Windows Update.
- Device health – checks Plug and Play device status and reported problems.
Usage
Run Windows PowerShell as Administrator.

Standard diagnostics:
.\AMD-SoundWire-Diagnostics.ps1

Extended power-state diagnostics:
.\AMD-SoundWire-Diagnostics.ps1 -ComparePower

The extended mode allows you to compare power states during idle, active playback and after approximately 30 seconds of inactivity.
Output
The script generates a timestamped plain-text diagnostic report that can be shared with technical support or attached to a troubleshooting discussion.
Safety and privacy
- No driver installation or removal.
- No registry modifications.
- No changes to power management settings.
- No changes to Windows Update settings.
- No automatic audio playback.
- No data transmission or telemetry.
- Device instance IDs and raw installation paths are excluded from the report.
The script is intended for diagnostic purposes only. It does not automatically repair or modify your system.

Developed during troubleshooting of an ASUS Zenbook S16 UM5606GA with AMD Ryzen AI 9 465 and Cirrus Logic SoundWire audio hardware. Syntax and report generation have been tested using simulated diagnostic data. Validation on physical Windows hardware is still pending.
