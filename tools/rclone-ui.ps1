<#
.SYNOPSIS
    Launches rclone's built-in local Web GUI on loopback (127.0.0.1).

.DESCRIPTION
    Zero-install UI for browsing remotes, inspecting mounts/stats, and running
    copy transfers from a browser. Binds strictly to 127.0.0.1 and generates a
    fresh ephemeral password each session so no credentials are stored in git.

    Conservation reminder: Inside the Web GUI Explorer, avoid Delete/Move actions;
    use copy/download/browse only.

.PARAMETER Port
    Local loopback port (default: 5572).

.PARAMETER NoBrowser
    Start the local Web GUI server without auto-opening the browser, and print the loopback URL.
#>

[CmdletBinding()]
param(
    [int]$Port = 5572,
    [switch]$NoBrowser
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not (Get-Command rclone -ErrorAction SilentlyContinue)) {
    throw "rclone is not on PATH. Install with: winget install Rclone.Rclone"
}

# Generate a fresh per-session ephemeral password (never persisted).
$bytes = New-Object byte[] 18
[System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
$sessionPass = [Convert]::ToBase64String($bytes) -replace '[+/=]', ''

$addr = "127.0.0.1:$Port"
Write-Host "Starting rclone built-in Web GUI on http://$addr (loopback only)" -ForegroundColor Cyan
Write-Host "Conservation rule: copy / browse / check ONLY. Never sync, delete, purge, rmdir, move, or dedupe." -ForegroundColor Yellow
Write-Host "Press Ctrl+C in this window to stop the Web GUI." -ForegroundColor DarkGray

$argsList = @(
    'rcd',
    '--rc-web-gui',
    '--rc-addr', $addr,
    '--rc-user', 'mulberry',
    '--rc-pass', $sessionPass
)

if ($NoBrowser) {
    $argsList += '--rc-web-gui-no-open-browser'
    Write-Host "Open manually: http://mulberry:$sessionPass@$addr" -ForegroundColor Green
}

& rclone @argsList
