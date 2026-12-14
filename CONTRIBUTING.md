# Contributing to LinWIN

Thanks for stopping by. LinWIN is a shell tool that creates a bootable
Windows USB drive from Linux. Bug reports, fixes, and small features are
all welcome.

## Reporting a bug

Open an issue with:

- your Linux distribution and version,
- the Windows ISO you used (version and where it came from),
- the exact command or steps you ran,
- the full error output, if any,
- the USB drive size and how it is connected.

## Making a change

1. Fork the repo and create a branch: `fix/short-description` or `feat/short-description`.
2. Keep the change small and focused. One fix per pull request.
3. The scripts are plain Bash. Run ShellCheck on what you changed:

   ```sh
   shellcheck *.sh
   ```

4. Test on a spare USB drive, never on a disk with data you need.
5. Open the pull request against `main` and describe what changed and how you tested it.

## Safety rules

LinWIN writes to block devices, so a few rules are not negotiable:

- Always confirm the target device with the user before writing to it.
- Never guess a device path. If detection is unsure, stop and ask.
- No `rm -rf` on paths built from unvalidated input.

## Review

Every PR gets a real review. If something needs changing, you will get a
comment saying exactly what and why, with an example where it helps. That is
not a rejection — fix it, push again, and we continue.

Commit messages in English, please.
