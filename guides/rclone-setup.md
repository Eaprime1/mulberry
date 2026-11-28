# Rclone Setup & Safe Transfer Guide (MULBERRY)

**Prima-clock:** 202611281335  
**Scope:** Windows laptop (`mulberrytree` pinnacle / `eaprime1/mulberry`)  
**Purpose:** Copy plain `.yml` / `.yaml` and Penumbra working files into Google Drive without Google Docs conversion, while preserving strict conservation bias.

---

## Architecture: System Binary vs. Tracked Repo

- **Binary (system layer, outside `mulberrytree`):** Installed via `winget install Rclone.Rclone` (`%LOCALAPPDATA%\Microsoft\WinGet\Links\rclone.exe`). Never clone rclone's source repo into `mulberrytree`.
- **Config & tokens (strictly local, NEVER committed):** Stored at `%APPDATA%\rclone\rclone.conf`. Never print, paste, or commit `rclone.conf` — this repo is public.
- **Tracked in `eaprime1/mulberry`:** Package declaration (`seeds/packages.yaml`), this guide, the conservation wrapper (`tools/rclone-safe.ps1`), and the built-in Web GUI launcher (`tools/rclone-ui.ps1`).

---

## Conservation Rules (Non-Negotiable)

1. **Allowed verbs only:** `copy`, `ls`, `lsd`, `lsf`, `check`.
2. **Never run:** `sync`, `bisync`, `delete`, `deletefile`, `purge`, `rmdir`, `rmdirs`, `move`, `moveto`, `dedupe`, `cleanup`. Nothing in Google Drive is ever deleted by automation.
3. **Dry-run first:** Always run `copy` with `--dry-run` (default in `tools/rclone-safe.ps1`) before passing `-Live`.
4. **Human OAuth sign-in:** Always open the local auth URL and let the Shepherd sign in and approve personally.
5. **Never expose `rclone.conf`:** Use `rclone config file` (path only), never `rclone config show` or `Get-Content` on the config file.

---

## First-Time Setup (PowerShell)

```powershell
# 1. Install or upgrade
winget install Rclone.Rclone
rclone version

# 2. Create the remote (opens browser for Google sign-in; suppresses config output)
rclone config create gdrive-penumbra drive scope=drive config_is_local=true config_change_team_drive=false --no-output

# 3. Read-only verification
.\tools\rclone-safe.ps1 -Action lsd -Remote "gdrive-penumbra:"
```

> **2026 Maintenance Note:** `rclone v1.76.0+` warns that rclone's shared default Google Drive `client_id` is being retired during 2026. When ready, create a personal Google Cloud **Desktop app** OAuth client ID (see <https://rclone.org/drive/#making-your-own-client-id>) and update the local remote via `rclone config`.

---

## Layered "Best of Best" Copy Workflow

Full-folder dry-runs over large directories can take too long and time out. Transfer in small, high-signal layers instead:

1. **Layer 1 — Highest-value YAML / manifest files first** (`-OnlyYaml` filters strictly to `*.yml` and `*.yaml` so uploads stay plain text and indentation survives):
   ```powershell
   # Preview (dry-run by default)
   .\tools\rclone-safe.ps1 -Action copy `
     -Source "C:\path\to\layer1-folder" `
     -Destination "gdrive-penumbra:🚥penumbra_stream/yaml-intake" `
     -OnlyYaml

   # Live copy once preview is clean
   .\tools\rclone-safe.ps1 -Action copy `
     -Source "C:\path\to\layer1-folder" `
     -Destination "gdrive-penumbra:🚥penumbra_stream/yaml-intake" `
     -OnlyYaml -Live

   # Verify arrival
   .\tools\rclone-safe.ps1 -Action lsf -Source "gdrive-penumbra:🚥penumbra_stream/yaml-intake"
   ```
2. **Layer 2+ — Expand by curated folder/batch**, verifying each layer with `lsf` or `check` before starting the next.

---

## Basic Web UI (Zero Extra Installs)

Launch rclone's built-in browser dashboard bound strictly to `127.0.0.1` with a fresh ephemeral session password:

```powershell
.\tools\rclone-ui.ps1
```

Stop it anytime with `Ctrl+C` in the terminal window.
