# Dev and local AI setup checklist (items 7 to 50)

Generic checklist for setting up a new Windows PC for a CS student who games. No personal info here.
Legend: [x] install by default, [ ] optional / install when needed. Notes say why.

## Coding (7 to 15)

- [x] **7. VS Code**: plus the Continue extension (local AI), essential language extensions (Python, C/C++, Java pack, CMake), a Nerd Font (JetBrains Mono).
- [x] **8. Git + GitHub CLI + ed25519 SSH key**: set `git config --global` name, email, `init.defaultBranch main`, `core.longpaths true`. The owner makes the GitHub account themselves, then runs `gh auth login` and adds the SSH key.
- [x] **9. Python via uv**: one uv environment per project. Skip Miniconda (two env managers confuse beginners).
- [x] **10. Node.js** (LTS or current) with npm. pnpm optional.
- [ ] **11. Docker Desktop**: only when a class needs it. Needs WSL2 (admin + restart), 2 to 4 GB RAM while running, and a Docker sign-in.
- [ ] **12. Claude Code**: needs a Claude plan or API key. Install when the owner has one.
- [ ] **13. Postman or Bruno**: skipped by default. If needed, prefer Bruno (offline, no account).
- [ ] **14. DBeaver Community**: install when a database class starts (admin installer).
- [x] **15. Obsidian**: set up a second-brain vault (PARA folders, Inbox, Daily, Zettelkasten, MOCs, Templates) plus a Karpathy-style LLM wiki section (raw sources, AI-maintained wiki, index, AGENTS.md instructions) and a Skills folder of prompts. Offline, no sync account.

## Local AI (16 to 24)

- [x] **16. Ollama**: models in a folder under the user's Developer folder. Main chat model about 8B, context 32K (fits a 12 GB GPU with `OLLAMA_FLASH_ATTENTION=1` and `OLLAMA_KV_CACHE_TYPE=q8_0`). Do not go past the model's native context (quality drops, and VRAM spills to RAM).
- [ ] **17. LM Studio**: optional. Nicer GUI and model browser, but heavier (500 MB+ app, 300 to 500 MB RAM open) and duplicates models. Ollama covers it.
- [ ] **18. Open WebUI**: skipped by default. Ollama's own chat window is enough.
- [x] **19. ComfyUI**: image, video and music generation, with launchers.
- [x] **20. Whisper (faster-whisper)**: local speech-to-text in a Voice Studio.
- [x] **21. Text-to-speech: Kokoro** (more natural). Piper only for weak hardware (tiny, fast, more robotic).
- [x] **22. RAG starter**: a Playground project with its own uv env, LlamaIndex + Ollama + a local embedding model (nomic-embed-text), "chat with my Notes folder" example.
- [ ] **23. AnythingLLM**: optional. Obsidian + VS Code (Ctrl+L with the notes folder) already covers chatting with your own documents.
- [ ] **24. CUDA toolkit**: only if compiling GPU code. Keep the NVIDIA Game Ready driver for a gaming PC (PyTorch and similar ship their own CUDA). Studio driver only for creative-first PCs.

## Rules that always apply
- Official sources only. No debloat scripts, registry cleaners, RAM cleaners or third-party driver updaters.
- No-sign-in, local AI by default. Telemetry off where a setting exists.
- Ask before anything needing admin, a restart, or a permanent delete. Log every change.

## Virtualization and home lab (25 to 33)
Checklist only; none of these are installed by default. Most belong on a separate lab machine, not the main gaming PC.

- [ ] **25. VMware Workstation Pro (free for personal use) or VirtualBox**: run VMs for labs. Pick one; Workstation Pro is faster on Windows, VirtualBox is open source. Hyper-V/WSL2 and other hypervisors can conflict, so check before installing.
- [ ] **26. Proxmox VE**: on an old PC or mini PC as a dedicated lab server. Not on the main PC (it replaces the OS).
- [ ] **27. Portainer**: browser UI for Docker containers. Needs Docker (item 11) or the Proxmox lab.
- [ ] **28. Pi-hole or AdGuard Home**: network-wide ad blocking. Runs on the lab box or a Raspberry Pi; only on a network you control (router DNS change).
- [ ] **29. Home Assistant**: smart home hub, best as a VM on Proxmox or on its own device.
- [ ] **30. Jellyfin**: your own media server. Lab box with storage.
- [ ] **31. Nextcloud**: your own cloud drive. Lab box; keep it updated, don't expose it to the internet without Tailscale.
- [ ] **32. Uptime Kuma**: monitors your lab services.
- [ ] **33. Tailscale**: reach the lab from anywhere without opening router ports. Needs an account. **Hari (30 Nov):** offered as an option in PC Manager so the iPhone companion works away from home; off by default, the owner installs and signs in themselves.

## Networking (34 to 38)
- [ ] **34. Wireshark**: packet capture for classes. Installs Npcap (admin). Only capture networks you own or have permission for.
- [ ] **35. Nmap / Zenmap**: network scanning. Only scan your own devices or lab ranges; scanning other people's networks can be illegal.
- [ ] **36. pfSense or OPNsense (in a VM)**: firewall/router lab. Needs item 25.
- [ ] **37. Cisco Packet Tracer (free with a Cisco Networking Academy account) or GNS3**: network simulation for networking classes.
- [ ] **38. PuTTY or MobaXterm**: SSH and serial. Windows Terminal already has OpenSSH built in; add these only for serial consoles or saved sessions.

## Security and hacking (39 to 45)
Legal, own-lab practice only. Keep targets inside an isolated VM network, never on the home LAN or the internet.

- [ ] **39. Kali Linux VM**: official image from kali.org, in item 25.
- [ ] **40. Burp Suite Community**: web app testing against your own lab targets.
- [ ] **41. Metasploitable / DVWA / OWASP Juice Shop**: intentionally vulnerable practice targets. Host-only network in the VM software.
- [ ] **42. Ghidra**: reverse engineering (NSA, open source, needs a JDK; one is already installed for Java).
- [ ] **43. Hashcat**: GPU password cracking for your own hashes and CTF exercises only. Heavy GPU load; watch temps in the app.
- [ ] **44. Wazuh or Security Onion**: SIEM / blue team practice. Lab box or a big VM (needs lots of RAM).
- [ ] **45. Garak + Promptfoo**: AI red teaming against your own local models (Ollama). Python/Node tools; use a uv env for Garak.

## Privacy, Tor and onion (46 to 50)
- [ ] **46. Tor Browser**: official download from torproject.org only. Hides your IP; .onion sites are high risk, never download or run files from them.
- [ ] **47. Tails OS on a USB stick**: amnesic OS, leaves no trace. Use a separate USB stick, verify the image per tails.net instructions.
- [ ] **48. Whonix (VMs)**: routes every connection through Tor. Needs item 25.
- [ ] **49. Mullvad VPN or Proton VPN**: paid (Proton has a free tier). Official apps only.
- [ ] **50. Signal, VeraCrypt and KeePassXC**: private messaging, encrypted drives/containers, and an offline password manager. Back up VeraCrypt volumes and the KeePassXC database; losing the password means losing the data.
