---
name: workdeck
description: Query the user's F:\Programming workspace via WorkDeck.exe ai (project status, Git/backup safety risks, Waiting on Me items, active AI claims and open threads, detected emulator ports). Use whenever the user asks what is happening across their projects, what needs their attention, which repos have uncommitted work or missing remotes, or whether another AI has an active claim.
---

# WorkDeck AI Skill

**WorkDeck** (`F:\Programming\blood\Projects\workdeck\WorkDeck.exe`) is a native Windows project
control panel for `F:\Programming`. It exposes a fast, read-only JSON CLI (`WorkDeck.exe ai ...`)
so AI assistants can inspect all projects in one command without scanning 20 folders manually.

## Commands

Run from PowerShell:

```powershell
$wd = "F:\Programming\blood\Projects\workdeck\WorkDeck.exe"

# Note: WorkDeck.exe is a /SUBSYSTEM:WINDOWS binary, so in Windows PowerShell 5.1
# pipe to Out-String (or pass --out <file>) so PowerShell waits for stdout.

# Overall summary (active/archived/empty counts, risks, waiting items, AI claims, open threads)
& $wd ai status --fresh | Out-String

# Active projects (add --all for archived/empty, or --group Trading|Epicenter|Platform|Blood)
& $wd ai projects | Out-String
& $wd ai projects --all | Out-String
& $wd ai projects --group Trading | Out-String

# Detailed view for a single project (git, worktrees, risks, waiting, claims, ports, ai_prompt)
& $wd ai project --name apex-compass | Out-String

# Everything waiting on the user across all repos (add --include-snoozed to see snoozed items)
& $wd ai waiting | Out-String

# All Critical and Warn Git/backup safety findings (Critical first)
& $wd ai risks | Out-String

# Active AI claims (including stale >3h flags) and open AI threads across all repos
& $wd ai claims | Out-String

# Force a fresh scan and update snapshot cache
& $wd ai rescan | Out-String

# Check or toggle Start with Windows
& $wd ai startup status | Out-String
& $wd ai startup on | Out-String
& $wd ai startup off | Out-String
```

## Notes

- Output is always JSON with `ok: true|false`. Pass `--out <path>` if you want the JSON saved to a file.
- Without `--fresh`, WorkDeck reuses its cached `snapshot.json` when it is under 60 seconds old.
- WorkDeck v1 is **strictly read-only** on every project folder and never reads `.env`, `secrets/`, or key files.
