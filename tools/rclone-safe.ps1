<#
.SYNOPSIS
    Safe, conservation-biased rclone wrapper for MULBERRY.

.DESCRIPTION
    Enforces the Shepherd's Google Drive conservation rule:
    - ALLOWED actions: copy, ls, lsd, lsf, check, version, listremotes, config-file
    - BLOCKED actions: sync, delete, deletefile, purge, rmdir, rmdirs, move, moveto, dedupe, cleanup, config show/dump
    - `copy` defaults to `--dry-run` unless `-Live` is explicitly passed.
    - Never reads, prints, or exposes `rclone.conf`.

.EXAMPLE
    # Read-only directory listing
    .\tools\rclone-safe.ps1 -Action lsd -Remote "gdrive-penumbra:"

.EXAMPLE
    # Layered YAML dry-run (default safe mode — changes nothing)
    .\tools\rclone-safe.ps1 -Action copy -Source "C:\path\to\layer1" -Destination "gdrive-penumbra:🚥penumbra_stream/yaml_layer1" -OnlyYaml

.EXAMPLE
    # Execute live copy AFTER reviewing dry-run output
    .\tools\rclone-safe.ps1 -Action copy -Source "C:\path\to\layer1" -Destination "gdrive-penumbra:🚥penumbra_stream/yaml_layer1" -OnlyYaml -Live
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Action,

    [string]$Source,
    [string]$Destination,
    [string]$Remote = "gdrive-penumbra:",

    [switch]$Live,
    [switch]$OnlyYaml,
    [int]$MaxDepth = 0,
    [string[]]$ExtraArgs = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

$blocked = @(
    'sync', 'bisync', 'delete', 'deletefile', 'purge',
    'rmdir', 'rmdirs', 'move', 'moveto', 'dedupe', 'cleanup',
    'config'
)

$normalized = $Action.Trim().ToLowerInvariant()

if ($blocked -contains $normalized) {
    throw "BLOCKED by MULBERRY conservation policy: '$Action' is disabled. Allowed actions: copy, ls, lsd, lsf, check, version, listremotes, config-file."
}

$allowed = @('copy', 'ls', 'lsd', 'lsf', 'check', 'version', 'listremotes', 'config-file')
if ($allowed -notcontains $normalized) {
    throw "Unknown or disallowed action '$Action'. Allowed actions: $($allowed -join ', ')."
}

if (-not (Get-Command rclone -ErrorAction SilentlyContinue)) {
    throw "rclone is not on PATH. Install with: winget install Rclone.Rclone"
}

switch ($normalized) {
    'version' {
        & rclone version
    }
    'listremotes' {
        & rclone listremotes
    }
    'config-file' {
        # Prints ONLY the file path — never the file contents.
        & rclone config file
    }
    { $_ -in @('ls', 'lsd', 'lsf') } {
        $target = if ($Source) { $Source } else { $Remote }
        $argsList = @($normalized, $target)
        if ($MaxDepth -gt 0) { $argsList += @('--max-depth', "$MaxDepth") }
        if ($OnlyYaml) { $argsList += @('--include', '*.yml', '--include', '*.yaml') }
        if ($ExtraArgs.Count -gt 0) { $argsList += $ExtraArgs }
        & rclone @argsList
    }
    'check' {
        if (-not $Source -or -not $Destination) {
            throw "Action 'check' requires both -Source and -Destination."
        }
        $argsList = @('check', $Source, $Destination)
        if ($OnlyYaml) { $argsList += @('--include', '*.yml', '--include', '*.yaml') }
        if ($ExtraArgs.Count -gt 0) { $argsList += $ExtraArgs }
        & rclone @argsList
    }
    'copy' {
        if (-not $Source -or -not $Destination) {
            throw "Action 'copy' requires both -Source and -Destination."
        }
        if (-not (Test-Path -LiteralPath $Source)) {
            throw "Local -Source path does not exist: $Source"
        }

        $argsList = @('copy', $Source, $Destination, '--stats', '15s', '-v')
        if ($OnlyYaml) { $argsList += @('--include', '*.yml', '--include', '*.yaml') }
        if (-not $Live) {
            $argsList += '--dry-run'
            Write-Host "[DRY-RUN] Preview only — no files will be copied. Pass -Live after verifying." -ForegroundColor Yellow
        } else {
            Write-Host "[LIVE COPY] Copying files (add/update only; nothing in destination is deleted)." -ForegroundColor Cyan
        }
        if ($ExtraArgs.Count -gt 0) { $argsList += $ExtraArgs }
        & rclone @argsList
    }
}
