REM Built by Hari - MIT License
@echo off
rem Installs the Continue and Ollama VS Code extensions. Not admin. Changes: adds two VS Code extensions.
rem Undo: code --uninstall-extension Continue.continue  and  code --uninstall-extension Ollama.ollama
rem Optional: set CODE_CMD to your code.cmd, LOG_DIR to where the log goes; use "set DRYRUN=1" to only print.
if not defined CODE_CMD set "CODE_CMD=%ProgramFiles%\Microsoft VS Code\bin\code.cmd"
if not defined LOG_DIR set "LOG_DIR=%USERPROFILE%\Developer - Hari\changelog"
if not exist "%CODE_CMD%" (
  echo VS Code not found at "%CODE_CMD%". Set CODE_CMD to the full path of code.cmd.
  exit /b 1
)
if not exist "%LOG_DIR%" mkdir "%LOG_DIR%"
set "LOG=%LOG_DIR%\vscode-ai-extensions.log"
if defined DRYRUN (
  echo Would install Continue.continue and Ollama.ollama with "%CODE_CMD%"
  exit /b 0
)
call "%CODE_CMD%" --install-extension Continue.continue --force > "%LOG%" 2>&1
call "%CODE_CMD%" --install-extension Ollama.ollama --force >> "%LOG%" 2>&1
call "%CODE_CMD%" --list-extensions >> "%LOG%" 2>&1
echo DONE >> "%LOG%"
echo Done. Log: "%LOG%"
