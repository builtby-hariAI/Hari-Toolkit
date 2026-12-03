![Hari-Toolkit project cover](docs/visuals/project-cover-202612.svg)

# Hari-Toolkit

> **Built by Hari.** Released under the [MIT License](LICENSE).

PowerShell scripts, checklists and notes for cleaning up and setting up a Windows PC (drivers, updates, apps,
startup and gaming tuning, local AI), for anyone setting up a new Windows PC who wants every change logged,
previewable with `-WhatIf`, and undoable.

[![License: MIT](https://img.shields.io/badge/license-MIT-blue)](LICENSE)
[![Platform: Windows](https://img.shields.io/badge/platform-Windows-0078D6)](#scripts)
[![PowerShell](https://img.shields.io/badge/language-PowerShell-5391FE)](scripts)
[![Status: 0.1.0 early](https://img.shields.io/badge/status-0.1.0%20early-yellow)](docs/STATUS.md)

Built by Hari. Companion to [PC Manager](https://github.com/builtby-hariAI/PC-Manager) and [HariAI](https://github.com/builtby-hariAI/HariAI).

## Quick links

| Need | Go to |
|---|---|
| Run order | [At a glance](#at-a-glance) |
| Script reference | [docs/SCRIPTS.md](docs/SCRIPTS.md) |
| Checklist | [checklists/dev-and-ai-setup.md](checklists/dev-and-ai-setup.md) |
| Progress | [docs/STATUS.md](docs/STATUS.md) |
| Contributing | [CONTRIBUTING.md](CONTRIBUTING.md) |
| Security | [SECURITY.md](SECURITY.md) |
| Issues | [Open issues](https://github.com/builtby-hariAI/Hari-Toolkit/issues) |
| Pull requests | [Open PRs](https://github.com/builtby-hariAI/Hari-Toolkit/pulls) |

## At a glance

Suggested order, inferred from the phase numbers in the script names and their dependencies (apps are
installed before their startup entries are turned off). There is no Phase 3 script yet (TBD).

```mermaid
flowchart TD
    S["Read the script, run it with -WhatIf first"] --> P1["phase1-admin.ps1 (admin)"]
    P1 --> P2["phase2-chipset.ps1 -Installer (admin)"]
    P2 --> WU["install-windows-updates.ps1 (admin)"]
    WU --> APPS["install-all.ps1 (admin)"]
    APPS --> MORE["Optional: install-extras, run-installers, install-msys2-mingw"]
    MORE --> P45["phase4-5-tuning.ps1 -ExpectedUser (admin)"]
    P45 --> SO["startup-off.ps1"]
    SO --> AI["Optional AI: pull-models, ollama-db-set.py, vscode-ai-extensions.cmd"]
    AI --> LOG["Record changes in the per-PC changelog"]
    FIX["As needed: fix-fancontrol-search.ps1, read-fans.ps1 (admin)"]
```

Per-PC log: copy [templates/changelog-template.md](templates/changelog-template.md).

## Safety

> [!WARNING]
> **Read a script before you run it, and try `-WhatIf` first.**
>
> - **Need an admin shell** (`#Requires -RunAsAdministrator`): `phase1-admin`, `phase2-chipset`,
>   `install-windows-updates`, `install-all`, `install-msys2-mingw`, `phase4-5-tuning`,
>   `fix-fancontrol-search`, `read-fans`.
> - **Support `-WhatIf` / `-Confirm`** (`SupportsShouldProcess`): every `.ps1` in `scripts\` except
>   `read-fans.ps1` (read-only).
> - **Ask before each change by default** (`ConfirmImpact = 'High'`): every admin script above except `read-fans`.
> - **Python / cmd dry runs**: `ollama-db-set.py --dry-run`, `set DRYRUN=1` for `vscode-ai-extensions.cmd`.
> - **Cannot be undone**: disk formatting in `phase1-admin.ps1 -DiskNamePattern` (asks first).

## Progress

Version 0.1.0. Phases 1, 2 and 4-5 have scripts; Phase 3 is TBD. Static checks exist; there are no behaviour
tests and no GitHub CI. Full table with evidence: [docs/STATUS.md](docs/STATUS.md).

## About

Hari's reusable scripts, checklists and notes for cleaning up and setting up a Windows PC. They are separate from the
PC Manager app: nothing here is run by the installer, and nothing here starts by itself at boot or login.

Every script takes its paths as parameters (run `Get-Help .\scripts\<name>.ps1 -Full`). Logs and registry
backups go to `-LogDir` (default `%USERPROFILE%\Developer - Hari\changelog`). Edit the app lists and installer
paths for the PC in front of you.

## Folders

| Folder | What's in it |
|---|---|
| `scripts\` | PowerShell / Python / cmd setup scripts (table below) |
| `checklists\` | `dev-and-ai-setup.md`: a numbered checklist of developer and local-AI tools to offer |
| `templates\` | A blank per-PC changelog |
| `tests\` | `Run-Checks.ps1`: static checks (parse, PSScriptAnalyzer, py_compile). It never runs the scripts |
| `docs\` | `SCRIPTS.md` (full reference) and `STATUS.md` (progress) |

## Scripts

"Admin" scripts stop with a clear error if the shell is not elevated. `-WhatIf` / `-Confirm` work on every script
marked yes; destructive steps also ask for confirmation by default. What each script changes, how to undo it,
and every parameter: [docs/SCRIPTS.md](docs/SCRIPTS.md).

| Script | Purpose | Admin | -WhatIf |
|---|---|---|---|
| `phase1-admin.ps1` | First admin pass: restore point, clock, optional time zone / update pin / blank-disk format | yes | yes |
| `phase2-chipset.ps1 -Installer <exe>` | Restore point, then a signed driver installer | yes | yes |
| `install-windows-updates.ps1` | Install pending Windows updates except drivers; never reboots | yes | yes |
| `install-all.ps1` | Install an app list with winget (official source only), pull Ollama models | yes | yes |
| `install-extras.ps1` | A few extra apps with winget | no | yes |
| `install-msys2-mingw.ps1 -Installer <exe>` | MSYS2 + UCRT64 gcc/g++/gdb/make, added to machine PATH | yes | yes |
| `run-installers.ps1` | Run downloaded installers one by one (valid signature only) | no | yes |
| `run-as-user.ps1 -Script <ps1>` | Run a script once as the interactive user via a one-shot scheduled task | no | yes |
| `phase4-5-tuning.ps1 -ExpectedUser <name>` | Startup apps off, Bing search off, Edge background off, Delivery Optimization LAN-only, Game Mode on, Game Bar capture off, transparency off, High performance plan | yes | yes |
| `startup-off.ps1` | Turn launchers off at startup (keeps them installed) | no | yes |
| `fix-fancontrol-search.ps1` | Reinstall FanControl (service) and rebuild the Windows Search index | yes | yes |
| `read-fans.ps1` | Read fan RPM + CPU/GPU temps (needs FanControl, PowerShell 7) | yes | n/a (read-only) |
| `ollama-db-inspect.py` | Back up and print Ollama's settings database | no | read-only |
| `ollama-db-set.py` | Change Ollama settings (model folder, network exposure, context length, cloud/websearch) | no | `--dry-run` |
| `pull-models.ps1` | Pull a few small chat models through Ollama | no | yes |
| `vscode-ai-extensions.cmd` | Install the Continue and Ollama VS Code extensions | no | `set DRYRUN=1` |

Run Python scripts with `python -I`.

## Checks

```powershell
pwsh ./tests/Run-Checks.ps1   # parse all .ps1, PSScriptAnalyzer, py_compile; runs nothing from scripts\
```

Run the checks locally; nothing in this repo runs on GitHub (no workflows). Details: [CONTRIBUTING.md](CONTRIBUTING.md).
Every script starts with `# Built by Hari - MIT License` (MIT, see `LICENSE`).

## Lessons learned

- The Claude desktop app sandboxes AppData: files it writes there land in Claude's own storage. Launch installers and apps through an admin prompt or a Task Scheduler task as the user (`run-as-user.ps1`).
- Silent installs can skip parts (FanControl's window, Ollama's folder setting). Check the app actually opens.
- Ollama remembers its model folder in its own settings database, which overrides the `OLLAMA_MODELS` variable.
- A wrong clock at setup can create a "future" restore point that blocks new ones for a day.
- Prebuilt PCs: keep the maker's RGB and motherboard software unless the owner says otherwise. Confirm every removal one item at a time.
- New NVIDIA driver: restart before opening the NVIDIA Control Panel.
