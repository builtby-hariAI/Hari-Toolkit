@echo off
"C:\Program Files\Microsoft VS Code\bin\code.cmd" --install-extension Continue.continue --force > "%USERPROFILE%\Developer - Hari\changelog\vscode-ai-extensions.log" 2>&1
"C:\Program Files\Microsoft VS Code\bin\code.cmd" --install-extension Ollama.ollama --force >> "%USERPROFILE%\Developer - Hari\changelog\vscode-ai-extensions.log" 2>&1
"C:\Program Files\Microsoft VS Code\bin\code.cmd" --list-extensions >> "%USERPROFILE%\Developer - Hari\changelog\vscode-ai-extensions.log" 2>&1
echo DONE >> "%USERPROFILE%\Developer - Hari\changelog\vscode-ai-extensions.log"
