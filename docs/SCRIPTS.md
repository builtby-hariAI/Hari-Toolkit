# Script reference

Facts below come from each script's code: `#Requires -RunAsAdministrator` (admin), `SupportsShouldProcess`
(`-WhatIf` / `-Confirm`), and its `param()` block. Full help: `Get-Help .\scripts\<name>.ps1 -Full`.

- **Admin = yes**: the script stops with an error if the shell is not elevated.
- **Asks first**: `ConfirmImpact = 'High'`, so PowerShell asks before each change unless you pass `-Confirm:$false`.
- Default `-LogDir`: `%USERPROFILE%\Developer - Hari\changelog` (logs, status files, `reg-backups\`).

[Back to README](../README.md) · [Status](STATUS.md) · [Contributing](../CONTRIBUTING.md)

## Summary

| Script | Purpose | Admin? | -WhatIf? |
|---|---|---|---|
| [`phase1-admin.ps1`](#phase1-adminps1) | First admin pass on a new PC | yes | yes (asks first) |
| [`phase2-chipset.ps1`](#phase2-chipsetps1) | Restore point, then a signed driver installer | yes | yes (asks first) |
| [`install-windows-updates.ps1`](#install-windows-updatesps1) | Install pending Windows updates except drivers | yes | yes (asks first) |
| [`install-all.ps1`](#install-allps1) | Install an app list with winget, pull Ollama models | yes | yes (asks first) |
| [`install-extras.ps1`](#install-extrasps1) | A few extra apps with winget | no | yes |
| [`install-msys2-mingw.ps1`](#install-msys2-mingwps1) | MSYS2 + UCRT64 gcc/g++/gdb/make | yes | yes (asks first) |
| [`run-installers.ps1`](#run-installersps1) | Run downloaded signed installers one by one | no | yes |
| [`run-as-user.ps1`](#run-as-userps1) | Run a script once as the interactive user | no | yes |
| [`phase4-5-tuning.ps1`](#phase4-5-tuningps1) | Startup, background, search and gaming tuning | yes | yes (asks first) |
| [`startup-off.ps1`](#startup-offps1) | Turn launchers off at startup | no | yes |
| [`fix-fancontrol-search.ps1`](#fix-fancontrol-searchps1) | Reinstall FanControl, rebuild Search index | yes | yes (asks first) |
| [`read-fans.ps1`](#read-fansps1) | Read fan RPM and temps (PowerShell 7) | yes | no (read-only) |
| [`pull-models.ps1`](#pull-modelsps1) | Pull small chat models through Ollama | no | yes |
| [`ollama-db-inspect.py`](#ollama-db-inspectpy) | Back up and print Ollama's settings DB | no | n/a (read-only) |
| [`ollama-db-set.py`](#ollama-db-setpy) | Change Ollama settings | no | `--dry-run` |
| [`vscode-ai-extensions.cmd`](#vscode-ai-extensionscmd) | Install Continue + Ollama VS Code extensions | no | `set DRYRUN=1` |
| [`../tests/Run-Checks.ps1`](#run-checksps1) | Static checks; never runs the scripts | no | n/a |

---

## phase1-admin.ps1

First admin pass: System Protection + restore point, time service + clock sync, optional time zone,
optional feature-update pin, optional blank-disk format, read-only checks.

- **Changes**: System Protection on the system drive, restore point, W32Time service; optionally time zone,
  `HKLM\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate`, and formats one blank (RAW) disk.
- **Undo**: `Set-TimeZone` back (old value is printed); import `reg-backups\WindowsUpdate-policy-before.reg`.
  Disk formatting cannot be undone.

Parameters:
- `-LogDir` (string)
- `-TimeZoneId` (string, optional; time zone left alone if omitted)
- `-TimeServers` (string[], default `time.windows.com`, `time.nist.gov`)
- `-TargetReleaseVersion` (string, optional, e.g. `25H2`; pins feature updates)
- `-ProductVersion` (string, default `Windows 11`)
- `-DiskNamePattern` (string, optional; only then is a blank disk formatted)
- `-DriveLetter` (one letter, default `G`)
- `-DriveLabel` (string, default `Games`)
- `-ShadowStoragePercent` (int 1-100, default `5`)

## phase2-chipset.ps1

Checks the installer's signature, creates a "Before drivers (Phase 2)" restore point, then runs the installer.
Stops if the signature is not valid or the restore point was not created.

- **Undo**: System Restore (`rstrui.exe`) to "Before drivers (Phase 2)", or uninstall the driver.

Parameters:
- `-Installer` (string, **required**)
- `-LogDir` (string)

## install-windows-updates.ps1

Installs pending software updates (not drivers). Licence-gated updates are skipped unless `-AcceptEulas`.
Never reboots.

- **Undo**: Settings > Windows Update > Update history > Uninstall updates (not every update can be removed).

Parameters:
- `-LogDir` (string)
- `-AcceptEulas` (switch)

## install-all.ps1

Installs `-Apps` with winget (official source, silent; licence-gated packages fail and are skipped). Pulls
`-Models` in a background job after Ollama installs. Progress: `<LogDir>\install-all-status.json`.

- **Undo**: Settings > Apps or `winget uninstall --id <id>`; `ollama rm <model>`; move `Ollama-startup.lnk.bak`
  back; re-enable aliases in Settings > App execution aliases.

Parameters:
- `-LogDir` (string)
- `-Apps` (hashtable[] of `id`, `name`, `scope`; default list in the script)
- `-Models` (string[]; default list in the script)
- `-OllamaPath` (string, default `%LOCALAPPDATA%\Programs\Ollama\ollama.exe`)
- `-SkipModels` (switch)
- `-RemoveOllamaAutostart` (switch, opt-in)
- `-RemovePythonAliases` (switch, opt-in)

## install-extras.ps1

Installs the winget IDs in `-Ids` (official source; no agreements auto-accepted).

- **Undo**: Settings > Apps or `winget uninstall --id <id>`.

Parameters:
- `-Ids` (string[], default Everything, WizTree, Signal, Obsidian)
- `-LogDir` (string)

## install-msys2-mingw.ps1

Installs MSYS2 under `-Root` (signed installer only), runs pacman for UCRT64 gcc/g++/gdb/make, appends
`<Root>\ucrt64\bin` to the machine PATH. Old PATH saved to `<LogDir>\path-before-msys2-<time>.txt`.

- **Undo**: uninstall MSYS2 in Settings > Apps; restore PATH from the saved file.

Parameters:
- `-Installer` (string, **required**)
- `-Root` (string, default `C:\msys64`)
- `-LogDir` (string)

## run-installers.ps1

Runs each installer in `-Installers` interactively, only if its Authenticode signature is valid. Progress:
`<LogDir>\run-installers-status.txt`.

- **Undo**: uninstall in Settings > Apps.

Parameters:
- `-InstallerRoot` (string, default `%USERPROFILE%\Downloads\Installers`)
- `-LogDir` (string)
- `-Installers` (hashtable[] of `n` = name, `f` = path; default list in the script)
- `-TimeoutMin` (int, default `30`, per installer)

## run-as-user.ps1

Runs a script once as the interactive user via a temporary scheduled task (limited run level,
`-ExecutionPolicy Bypass`), then removes the task. Only point it at scripts you have read.

- **Undo**: nothing; the task is removed. An existing task with the same `-Name` is replaced.

Parameters:
- `-Script` (string, **required**)
- `-Name` (string, default `Hari-Toolkit-RunAsUser`)
- `-TimeoutMin` (int, default `40`)
- `-PowerShellPath` (string, optional; defaults to `pwsh.exe`, then `powershell.exe`)

## phase4-5-tuning.ps1

Phase 4 (startup, background, Windows Search) and Phase 5 (gaming) tuning. Stops if not run as
`-ExpectedUser`. Every registry key is exported to `reg-backups` first; safe to re-run. Does not disable
services, touch the page file, Defender, hibernation or scheduled tasks, or delete Run values.

- **Undo**: `reg import` the matching `.reg` from `reg-backups`; power plan:
  `powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e` (Balanced).

Parameters:
- `-ExpectedUser` (string, **required**)
- `-LogDir` (string)
- `-StartupApps` (string[], default `Steam`, `Discord`; Edge auto-launch always included)
- `-DisableRealtekStartup` (switch)
- `-SkipDeliveryOptimization` (switch; otherwise Delivery Optimization is set LAN-only)

## startup-off.ps1

Marks HKCU Run entries matching `-Pattern` as disabled in StartupApproved. Apps stay installed; Run values stay.
Both keys are exported to `reg-backups` first.

- **Undo**: Task Manager > Startup apps > Enable, or `reg import` the saved `startupapproved-run-before-*.reg`.

Parameters:
- `-LogDir` (string)
- `-Pattern` (regex, default `GHUB|LGHUB|Logitech|Medal|Overwolf|Battle\.?net|Riot|Epic`)

## fix-fancontrol-search.ps1

(1) Reinstalls FanControl from its signed installer so its service is installed. (2) Stops Windows Search,
deletes the index files, restarts it (Windows rebuilds the index).

- **Undo**: none needed for the index; uninstall FanControl in Settings > Apps.

Parameters:
- `-InstallerDir` (string, default `%USERPROFILE%\Downloads\Installers\Apps\winget\Rem0o.FanControl`)
- `-SearchDataDir` (string, default `%ProgramData%\Microsoft\Search\Data\Applications\Windows`)
- `-LogDir` (string)
- `-SkipFanControl` (switch)
- `-SkipSearchRebuild` (switch)

## read-fans.ps1

Read-only. Lists fan RPMs and key temperatures using FanControl's LibreHardwareMonitor library.
Needs FanControl installed and PowerShell 7 (`#Requires -Version 7.0`). Writes only `-OutFile`.

Parameters:
- `-FanControlDir` (string, default `%ProgramFiles(x86)%\FanControl`)
- `-OutFile` (string, default `...\changelog\fans-now.txt`)

## pull-models.ps1

Pulls `-Models` with Ollama (several GB) and writes a status file.

- **Undo**: `ollama rm <model>`.

Parameters:
- `-OllamaPath` (string, default `%LOCALAPPDATA%\Programs\Ollama\ollama.exe`)
- `-StatusFile` (string, default `...\changelog\install-models-status.json`)
- `-Models` (string[]; default list in the script)

## ollama-db-inspect.py

Read-only. Backs up Ollama's `db.sqlite` and prints its tables and settings. Run with `python -I`.

Arguments:
- `--db` (path, default `%LOCALAPPDATA%\Ollama\db.sqlite`)
- `--log-dir` (dir for the report and backup)

## ollama-db-set.py

Changes only the Ollama settings you pass. Backs up first. Refuses if Ollama is running (unless `--force`).
Run with `python -I`.

- **Undo**: with Ollama stopped, copy the backup `.sqlite` back over `db.sqlite`.

Arguments:
- `--db` (path), `--log-dir` (dir)
- `--models` (model folder)
- `--expose` (`0`/`1`; 1 = listen on the network)
- `--context-length` (int)
- `--airplane-mode` (`0`/`1`; 1 = cloud features off)
- `--websearch` (`0`/`1`)
- `--dry-run` (show changes, write nothing)
- `--force` (continue even if Ollama looks like it is running)

## vscode-ai-extensions.cmd

Installs the `Continue.continue` and `Ollama.ollama` VS Code extensions.

- **Undo**: `code --uninstall-extension Continue.continue` and `code --uninstall-extension Ollama.ollama`.

Environment variables:
- `CODE_CMD` (default `%ProgramFiles%\Microsoft VS Code\bin\code.cmd`)
- `LOG_DIR` (default `%USERPROFILE%\Developer - Hari\changelog`)
- `DRYRUN` (set to `1` to only print)

## Run-Checks.ps1

`tests/Run-Checks.ps1`: parses every `.ps1`, checks the licence header on every script, runs PSScriptAnalyzer
with `PSScriptAnalyzerSettings.psd1`, and runs `py_compile` on the `.py` files. Exit 0 = pass, 1 = fail.

Parameters:
- `-RequireAnalyzer` (switch; fail instead of skip if PSScriptAnalyzer cannot be installed)
