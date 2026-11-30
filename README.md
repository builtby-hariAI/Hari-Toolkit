# Hari-Toolkit

Built by Hari. Companion to [PC Manager](https://github.com/builtby-hariAI/PC-Manager) and [HariAI](https://github.com/builtby-hariAI/HariAI).

Hari's reusable scripts, checklists and notes for cleaning up and setting up a Windows PC. They are separate from the
PC Manager app: nothing here is run by the installer, and nothing here starts by itself at boot or login.

**Read a script before you run it, and try `-WhatIf` first** (where the table says yes). Every script takes its
paths as parameters (run `Get-Help .\scripts\<name>.ps1 -Full`). Logs and registry backups go to
`-LogDir` (default `%USERPROFILE%\Developer - Hari\changelog`). Edit the app lists and installer paths for the
PC in front of you.

## Folders

| Folder | What's in it |
|---|---|
| `scripts\` | PowerShell / Python / cmd setup scripts (table below) |
| `checklists\` | `dev-and-ai-setup.md`: a numbered checklist of developer and local-AI tools to offer |
| `templates\` | A blank per-PC changelog |
| `tests\` | `Run-Checks.ps1`: static checks (parse, PSScriptAnalyzer, py_compile). It never runs the scripts |

## Scripts

"Admin" scripts stop with a clear error if the shell is not elevated. `-WhatIf` / `-Confirm` work on every script
marked yes; destructive steps also ask for confirmation by default.

| Script | Purpose | Admin | -WhatIf | What it changes | How to undo |
|---|---|---|---|---|---|
| `phase1-admin.ps1` | First admin pass on a new PC | yes | yes | System Protection + restore point; time service + clock sync; optional `-TimeZoneId`, `-TargetReleaseVersion` (pins feature updates, policy key), `-DiskNamePattern` (formats a blank disk, asks first) | `Set-TimeZone` back (the old value is printed); import `reg-backups\WindowsUpdate-policy-before.reg`; formatting cannot be undone |
| `phase2-chipset.ps1 -Installer <exe>` | Restore point, then a signed driver installer | yes | yes | Creates a restore point, runs the installer (stops if no restore point or bad signature) | System Restore to "Before drivers (Phase 2)", or uninstall the driver |
| `install-windows-updates.ps1` | Install pending Windows updates except drivers | yes | yes | Installs updates; licence-gated ones are skipped unless `-AcceptEulas`; never reboots | Settings > Windows Update > Update history > Uninstall updates |
| `install-all.ps1` | Install an app list with winget (official source only), pull Ollama models | yes | yes | Installs apps; pulls models (`-SkipModels` to skip); opt-in `-RemoveOllamaAutostart`, `-RemovePythonAliases` | Settings > Apps / `winget uninstall`; `ollama rm`; move `Ollama-startup.lnk.bak` back; re-enable aliases in Settings > App execution aliases |
| `install-extras.ps1` | A few extra apps with winget | no | yes | Installs the apps in `-Ids` | Settings > Apps / `winget uninstall` |
| `install-msys2-mingw.ps1 -Installer <exe>` | MSYS2 + UCRT64 gcc/g++/gdb/make | yes | yes | Installs MSYS2 under `-Root`, runs pacman, appends `ucrt64\bin` to the machine PATH (old PATH saved in LogDir) | Uninstall MSYS2; restore PATH from the saved file |
| `run-installers.ps1` | Run downloaded installers one by one (valid signature only) | no | yes | Runs the installers you list (`-Installers`) | Uninstall in Settings > Apps |
| `run-as-user.ps1 -Script <ps1>` | Run a script once as the interactive user via a one-shot scheduled task | no | yes | Registers a temporary scheduled task (`-Name`), runs the script (with `-ExecutionPolicy Bypass`), removes the task, stops it at `-TimeoutMin` | Nothing to undo; the task is removed |
| `phase4-5-tuning.ps1 -ExpectedUser <name>` | Startup apps off, Bing search off, Edge background off, Delivery Optimization LAN-only, Game Mode on, Game Bar capture off, transparency off, High performance plan | yes | yes | HKCU/HKLM registry values and the active power plan; every key is exported first to `reg-backups`; Run values are never deleted | `reg import` the saved `.reg`; `powercfg /setactive 381b4222-f694-41f0-9685-ff5bb260df2e` (Balanced) |
| `startup-off.ps1` | Turn launchers off at startup (keeps them installed) | no | yes | HKCU StartupApproved flags for names matching `-Pattern` | Task Manager > Startup apps > Enable, or `reg import` the saved backup |
| `fix-fancontrol-search.ps1` | Reinstall FanControl (service) and rebuild the Windows Search index | yes | yes | Stops FanControl, runs its signed installer; stops WSearch, deletes the index files, restarts it (`-SkipFanControl`, `-SkipSearchRebuild`) | Index rebuilds itself; uninstall FanControl in Settings > Apps |
| `read-fans.ps1` | Read fan RPM + CPU/GPU temps (needs FanControl, PowerShell 7) | yes | n/a (read-only) | Writes only the report file `-OutFile` | Delete the report |
| `ollama-db-inspect.py` | Back up and print Ollama's settings database | no | read-only | Writes a backup copy + report into `--log-dir` | Delete them |
| `ollama-db-set.py` | Change Ollama settings (model folder, network exposure, context length, cloud/websearch) | no | `--dry-run` | Only the settings you pass; backup first; refuses if Ollama is running (`--force` overrides) | Copy the backup `.sqlite` back over `db.sqlite` with Ollama stopped |
| `pull-models.ps1` | Pull a few small chat models through Ollama | no | yes | Downloads models into Ollama's model folder | `ollama rm <model>` |
| `vscode-ai-extensions.cmd` | Install the Continue and Ollama VS Code extensions | no | `set DRYRUN=1` | Adds two VS Code extensions (`CODE_CMD`, `LOG_DIR` env overrides) | `code --uninstall-extension <id>` |

Run Python scripts with `python -I`.

## Checks

```powershell
pwsh ./tests/Run-Checks.ps1   # parse all .ps1, PSScriptAnalyzer, py_compile; runs nothing from scripts\
```

CI (`.github/workflows/ci.yml`) runs the same checks on `windows-latest` plus a gitleaks secret scan.
Every script starts with `# Built by Hari - MIT License` (MIT, see `LICENSE`).

## Lessons learned

- The Claude desktop app sandboxes AppData: files it writes there land in Claude's own storage. Launch installers and apps through an admin prompt or a Task Scheduler task as the user (`run-as-user.ps1`).
- Silent installs can skip parts (FanControl's window, Ollama's folder setting). Check the app actually opens.
- Ollama remembers its model folder in its own settings database, which overrides the `OLLAMA_MODELS` variable.
- A wrong clock at setup can create a "future" restore point that blocks new ones for a day.
- Prebuilt PCs: keep the maker's RGB and motherboard software unless the owner says otherwise. Confirm every removal one item at a time.
- New NVIDIA driver: restart before opening the NVIDIA Control Panel.
