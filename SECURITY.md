# Security policy

Many scripts here run as administrator and change the registry, drivers, services, PATH and installed apps.
A bug in one can harm a PC, so please report security problems privately.

## What counts

- A script doing something its help does not say (especially as admin).
- `-WhatIf` not stopping a change.
- An installer running without a valid signature check, or from a non-official source.
- A backup or undo step that does not work.
- Anything that exposes a service to the network without being asked (for example Ollama `--expose`).

## How to report privately

- **Do not** put details in a public issue or PR.
- GitHub private vulnerability reporting is **not enabled yet** for this repo (TBD: owner to enable it under
  Settings > Code security). Once on, use **Security > Report a vulnerability** on the repo page.
- Until then, open an issue titled "Security contact request" with **no details**, and the maintainer will
  reply with a private channel.

Please include: the script, the parameters, Windows version, and `-WhatIf` / transcript output (remove
personal paths or names).

## Supported versions

Only the latest `main` is supported. There are no release branches.

## Response time

TBD. This is a personal project maintained by one person.
