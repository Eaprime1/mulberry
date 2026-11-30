<#
.SYNOPSIS
    Launches a strictly read-only local browser UI for browsing an rclone remote on loopback (127.0.0.1).

.DESCRIPTION
    Zero-install, conservation-safe browser explorer powered by `rclone serve http --read-only`.
    Enforces read-only access at both the HTTP protocol layer (GET/HEAD browse & download only)
    and rclone's VFS (`--read-only`), so remote files can never be deleted, moved, or overwritten
    from the browser UI.

    Binds strictly to 127.0.0.1 and generates a fresh ephemeral password each session so no
    credentials are stored in git. For copying files into Drive, use `tools/rclone-safe.ps1`
    (dry-run by default).

.PARAMETER Remote
    Remote (and optional subpath) to browse read-only (default: gdrive-penumbra:).

.PARAMETER Port
    Local loopback port (default: 5572).

.PARAMETER NoBrowser
    Start the local read-only HTTP browser without auto-opening the default browser.
#>

[CmdletBinding()]
param(
    [string]$Remote = "gdrive-penumbra:",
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
$url = "http://$addr"

Write-Host "Starting strictly READ-ONLY rclone browser for '$Remote' on $url (loopback only)" -ForegroundColor Cyan
Write-Host "URL:              $url" -ForegroundColor Green
Write-Host "Username:         mulberry" -ForegroundColor Green
Write-Host "Session Password: $sessionPass" -ForegroundColor Green
Write-Host "Mode:             READ-ONLY (browse/download only; use tools/rclone-safe.ps1 for dry-run/live copy)" -ForegroundColor Yellow
Write-Host "Press Ctrl+C in this window to stop the browser server." -ForegroundColor DarkGray

if (-not $NoBrowser) {
    Start-Process $url
}

$argsList = @(
    'serve', 'http', $Remote,
    '--read-only',
    '--addr', $addr,
    '--user', 'mulberry',
    '--pass', $sessionPass
)

& rclone @argsList
if ($LASTEXITCODE -ne 0) {
    exit $LASTEXITCODE
}
