# Hari-Toolkit

Built by Hari. Companion to [PC Manager](https://github.com/builtby-hariAI/PC-Manager) and [HariAI](https://github.com/builtby-hariAI/HariAI).

Hari's reusable scripts, checklists and notes for cleaning up and setting up a Windows PC. They are separate from the
PC Manager app: nothing here is run by the installer.

**Read a script before you run it.** Most of them write a log (and back up registry keys or settings first) under
`%USERPROFILE%\Developer - Hari\changelog` or `%USERPROFILE%\Developer\Developer - Hari\Changelog`; edit those paths,
the app lists and the drive letters (several scripts assume a games drive `G:`) for the PC in front of you.

## Folders

| Folder | What's in it |
|---|---|
| `scripts\` | PowerShell / Python setup scripts (table below) |
| `checklists\` | `dev-and-ai-setup.md`: a numbered checklist of developer and local-AI tools to offer |
| `templates\` | A blank per-PC changelog |

## Scripts

| Script | What it does | Needs admin |
|---|---|---|
| `phase1-admin.ps1` | Restore point, time zone + clock sync, pin feature updates, set up a blank second SSD, Secure Boot / boot-time checks | yes |
| `phase2-chipset.ps1` | Restore point "Before drivers", then the chipset installer (stops if the restore point fails) | yes |
| `install-windows-updates.ps1` | Installs all pending Windows updates except drivers | yes |
| `install-all.ps1` | Installs a list of apps with winget, official source only (edit the list first) | yes |
| `install-extras.ps1` | A few extra apps with winget (Everything, WizTree, Signal, Obsidian) | no |
| `install-msys2-mingw.ps1` | MSYS2 + the UCRT64 gcc/g++/gdb toolchain, added to PATH | yes |
| `run-installers.ps1` | Opens downloaded installers one after another, only if their signature is valid | no |
| `run-as-user.ps1` | Runs a script once as the interactive user through a one-shot scheduled task | no |
| `phase4-5-tuning.ps1 -ExpectedUser <name>` | Startup apps off, Bing search off, Game Mode on, Game Bar capture off, High performance plan (backs up every key) | yes |
| `startup-off.ps1` | Turns launchers off at startup (keeps them installed) | no |
| `fix-fancontrol-search.ps1` | Reinstalls FanControl with its service and rebuilds the Windows Search index | yes |
| `read-fans.ps1` | Reads fan RPM + CPU/GPU temps (needs FanControl installed, run with PowerShell 7) | yes |
| `ollama-db-inspect.py` / `ollama-db-set.py` | Back up and inspect / fix Ollama's settings database (model folder, network exposure) | no |
| `pull-models.ps1` | Pulls a few small chat models through a running Ollama | no |
| `vscode-ai-extensions.cmd` | Installs the Continue and Ollama VS Code extensions | no |

Run Python scripts with `python -I`.

## Lessons learned

- The Claude desktop app sandboxes AppData: files it writes there land in Claude's own storage. Launch installers and apps through an admin prompt or a Task Scheduler task as the user (`run-as-user.ps1`).
- Silent installs can skip parts (FanControl's window, Ollama's folder setting). Check the app actually opens.
- Ollama remembers its model folder in its own settings database, which overrides the `OLLAMA_MODELS` variable.
- A wrong clock at setup can create a "future" restore point that blocks new ones for a day.
- Prebuilt PCs: keep the maker's RGB and motherboard software unless the owner says otherwise. Confirm every removal one item at a time.
- New NVIDIA driver: restart before opening the NVIDIA Control Panel.
