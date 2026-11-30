# Status

Last updated: 2026-11-30 · Version: 0.1.0 (from the "Initial import: Hari-Toolkit 0.1.0" commit)

Legend: ✅ done · 🟡 partial / in progress · ⬜ not started

[Back to README](../README.md) · [Script reference](SCRIPTS.md)

## Toolkit

| Item | State | Evidence |
|---|---|---|
| Phase 1 script (first admin pass) | ✅ | `scripts/phase1-admin.ps1` |
| Phase 2 script (restore point + driver) | ✅ | `scripts/phase2-chipset.ps1` |
| Phase 3 script | ⬜ | TBD: no `phase3` script or doc in the repo |
| Phase 4-5 script (startup + gaming tuning) | ✅ | `scripts/phase4-5-tuning.ps1` |
| App installs (winget, signed installers, MSYS2) | ✅ | `install-all`, `install-extras`, `run-installers`, `install-msys2-mingw` |
| Local AI helpers (Ollama, VS Code) | ✅ | `pull-models.ps1`, `ollama-db-*.py`, `vscode-ai-extensions.cmd` |
| Paths as parameters on every script | ✅ | `param()` blocks; commit `cb3b85f` |
| `-WhatIf` on every state-changing `.ps1` | ✅ | `SupportsShouldProcess` in 12 of 13 `.ps1`; `read-fans.ps1` is read-only |
| Admin check on admin scripts | ✅ | `#Requires -RunAsAdministrator` in 8 scripts |
| Licence header on every script | ✅ | Line 1 of each script; enforced by `tests/Run-Checks.ps1` |
| Comment-based help | ✅ | `.SYNOPSIS` in all 13 `.ps1` + `tests/Run-Checks.ps1` |

## Quality and repo

| Item | State | Evidence |
|---|---|---|
| Static checks (parse, analyzer, py_compile) | ✅ | `tests/Run-Checks.ps1` exists; last full pass result TBD |
| Python files compile | ✅ | `py_compile` passed on both `.py` files (2026-11-30) |
| Behaviour tests (Pester etc.) | ⬜ | None; checks never run the scripts |
| CI on GitHub | ⬜ | No `.github/workflows` (README: run checks locally) |
| Checklist (items 7-50) | 🟡 | `checklists/dev-and-ai-setup.md`; only some items have scripts |
| README, script reference, contributing | 🟡 | Added on branch `docs/github-polish` (pending merge) |
| Issue and PR templates | 🟡 | Added on branch `docs/github-polish` (pending merge) |
| Private vulnerability reporting | ⬜ | Disabled on GitHub; see [SECURITY.md](../SECURITY.md) |

## Checklist coverage by scripts

| Checklist item | State | Evidence |
|---|---|---|
| 7. VS Code + Continue | 🟡 | `vscode-ai-extensions.cmd` (extensions only) |
| 15. Obsidian | 🟡 | `install-extras.ps1` installs the app; vault setup not scripted |
| 16. Ollama | ✅ | `install-all.ps1` (`Ollama.Ollama`), `ollama-db-set.py` |
| 34. Wireshark | ✅ | `install-all.ps1` (`WiresharkFoundation.Wireshark`) |
| 49. Proton VPN | ✅ | `install-all.ps1` (`Proton.ProtonVPN`) |
| 50. Signal, VeraCrypt, KeePassXC | 🟡 | Signal in `install-extras.ps1`; others not scripted |
| Other items | ⬜ | Checklist only; no script |

## How to update this page

Change a row only when the repo shows it (a file, a commit, a check result). Put unknowns as TBD.
Bump "Last updated".
