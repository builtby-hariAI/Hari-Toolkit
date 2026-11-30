# Contributing

Thanks for helping. These scripts change real PCs, often as admin, so changes are kept small, previewable and
undoable.

[Back to README](README.md) · [Script reference](docs/SCRIPTS.md) · [Status](docs/STATUS.md)

## Run the checks

There is no GitHub CI. Run the checks locally before opening a PR and paste the summary line into the PR.

```powershell
pwsh ./tests/Run-Checks.ps1                    # parse, header check, PSScriptAnalyzer, py_compile
pwsh ./tests/Run-Checks.ps1 -RequireAnalyzer   # fail (not skip) if PSScriptAnalyzer can't load
```

- Exit code `0` = all passed, `1` = something failed.
- It never runs anything in `scripts\`.
- If PSScriptAnalyzer is missing it tries `Install-Module PSScriptAnalyzer -Scope CurrentUser`.

PSScriptAnalyzer on its own, with the repo's settings:

```powershell
Invoke-ScriptAnalyzer -Path . -Recurse -Settings ./PSScriptAnalyzerSettings.psd1
```

The settings exclude `PSAvoidUsingWriteHost` (interactive console scripts) and
`PSAvoidUsingPositionalParameters`. Warnings and errors fail the check.

Then try your script on a Windows PC with `-WhatIf` and include that output in the PR.

## Script conventions

Follow what the existing scripts do:

1. **Line 1** is exactly `# Built by Hari - MIT License` (`REM Built by Hari - MIT License` in `.cmd`).
   `Run-Checks.ps1` fails without it.
2. **Admin scripts** have `#Requires -RunAsAdministrator` on line 2.
3. **Comment-based help** with `.SYNOPSIS` and `.DESCRIPTION`. The description says:
   - `Admin.` or `Not admin.`
   - `Supports -WhatIf.` (and `/ -Confirm` where relevant)
   - what it changes, and an `Undo:` line.
4. **`[CmdletBinding(SupportsShouldProcess)]`** on anything that changes state; add `ConfirmImpact = 'High'`
   for destructive or admin changes. Wrap each change in `$PSCmdlet.ShouldProcess(...)`.
5. **Paths and lists are parameters**, never hard-coded in the body. Use `-LogDir` with the default
   `(Join-Path $env:USERPROFILE 'Developer - Hari\changelog')`.
6. **Logging**: `Start-Transcript` into `-LogDir`; log and status writes use `-WhatIf:$false` so `-WhatIf`
   still records what would happen.
7. **Back up before changing**: export registry keys to `<LogDir>\reg-backups` and save old values (PATH,
   time zone) so the undo is real.
8. **Installers**: check `Get-AuthenticodeSignature` is `Valid` before running; winget uses `--source winget`
   and does not auto-accept agreements.
9. **Python**: `argparse`, a `--dry-run` for anything that writes, back up first; run with `python -I`.
10. **Checklist rules** apply: official sources only; no debloat scripts, registry cleaners or third-party
    driver updaters; ask before admin, restart or permanent delete.

When you add or change a script, update `README.md` (script table), `docs/SCRIPTS.md` and `docs/STATUS.md`.

## Branch and PR flow

1. Branch from `main`: `fix/<short-name>`, `feat/<short-name>` or `docs/<short-name>`.
2. Keep commits focused (one script or one topic each).
3. Open a PR to `main` and fill in the template (checks output, `-WhatIf` output, Windows version).
4. Do not push to `main` directly.

## Reporting

- Bugs and ideas: [Issues](https://github.com/builtby-hariAI/Hari-Toolkit/issues/new/choose).
- Security problems: see [SECURITY.md](SECURITY.md), not a public issue.
