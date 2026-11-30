<#
.SYNOPSIS
    Safe, conservation-biased rclone wrapper for MULBERRY.

.DESCRIPTION
    Enforces the Shepherd's Google Drive conservation rule:
    - ALLOWED actions: copy, ls, lsd, lsf, check, version, listremotes, config-file
    - BLOCKED actions: sync, bisync, delete, deletefile, purge, rmdir, rmdirs, move, moveto, dedupe, cleanup, config
    - BLOCKED ExtraArgs: dry-run overrides (--dry-run*, -n*), destructive flags (--delete*, --remove-empty-dirs), and config overrides (--config*).
    - `copy` defaults to `--dry-run` unless `-Live` is explicitly passed.
    - `-OnlyYaml` matches `**.yml` and `**.yaml` recursively across nested folders.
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

# Reject ExtraArgs that could disable dry-run, delete remote files, or redirect config.
$blockedFlagPattern = '^(?i)(--dry-run(=.*)?|-n(=.*)?|--delete.*|--remove-empty-dirs(=.*)?|--config(=.*)?)$'
foreach ($arg in $ExtraArgs) {
    if ($arg -match $blockedFlagPattern) {
        throw "BLOCKED by MULBERRY conservation policy: ExtraArgs flag '$arg' is not allowed. Use -Live explicitly to execute a live copy."
    }
}

if (-not (Get-Command rclone -ErrorAction SilentlyContinue)) {
    throw "rclone is not on PATH. Install with: winget install Rclone.Rclone"
}

function Invoke-RcloneChecked {
    param([string[]]$Arguments)
    & rclone @Arguments
    if ($LASTEXITCODE -ne 0) {
        exit $LASTEXITCODE
    }
}

function Test-IsRemotePath {
    param([string]$PathValue)
    # rclone remotes have a 2+ character name before ':' (single-letter prefixes like C:\ are local Windows drives).
    return ($PathValue -match '^[a-zA-Z0-9_.-]{2,}:')
}

switch ($normalized) {
    'version' {
        Invoke-RcloneChecked -Arguments @('version')
    }
    'listremotes' {
        Invoke-RcloneChecked -Arguments @('listremotes')
    }
    'config-file' {
        # Prints ONLY the file path — never the file contents.
        Invoke-RcloneChecked -Arguments @('config', 'file')
    }
    { $_ -in @('ls', 'lsd', 'lsf') } {
        $target = if ($Source) { $Source } else { $Remote }
        $argsList = @($normalized, $target)
        if ($MaxDepth -gt 0) { $argsList += @('--max-depth', "$MaxDepth") }
        if ($OnlyYaml) { $argsList += @('--include', '**.yml', '--include', '**.yaml') }
        if ($ExtraArgs.Count -gt 0) { $argsList += $ExtraArgs }
        Invoke-RcloneChecked -Arguments $argsList
    }
    'check' {
        if (-not $Source -or -not $Destination) {
            throw "Action 'check' requires both -Source and -Destination."
        }
        $argsList = @('check', $Source, $Destination)
        if ($OnlyYaml) { $argsList += @('--include', '**.yml', '--include', '**.yaml') }
        if ($ExtraArgs.Count -gt 0) { $argsList += $ExtraArgs }
        Invoke-RcloneChecked -Arguments $argsList
    }
    'copy' {
        if (-not $Source -or -not $Destination) {
            throw "Action 'copy' requires both -Source and -Destination."
        }
        if (-not (Test-IsRemotePath -PathValue $Source) -and -not (Test-Path -LiteralPath $Source)) {
            throw "Local -Source path does not exist: $Source"
        }

        $argsList = @('copy', $Source, $Destination, '--stats', '15s', '-v')
        if ($OnlyYaml) { $argsList += @('--include', '**.yml', '--include', '**.yaml') }
        # Append caller-supplied ExtraArgs BEFORE enforcing --dry-run so dry-run stays authoritative.
        if ($ExtraArgs.Count -gt 0) { $argsList += $ExtraArgs }
        if (-not $Live) {
            $argsList += '--dry-run'
            Write-Host "[DRY-RUN] Preview only — no files will be copied. Pass -Live after verifying." -ForegroundColor Yellow
        } else {
            Write-Host "[LIVE COPY] Copying files (add/update only; nothing in destination is deleted)." -ForegroundColor Cyan
        }
        Invoke-RcloneChecked -Arguments $argsList
    }
}
