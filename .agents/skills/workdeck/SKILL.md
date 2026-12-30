---
name: workdeck
description: Query and control the user's F:\Programming workspace via WorkDeck.exe ai (project status, Git/backup safety risks, Waiting on Me items, active AI claims and open threads, live localhost port map, managed local services, service logs, and rotating local backups). Use whenever the user asks what is happening across their projects, what needs their attention, which repos have uncommitted work or missing remotes, what ports or services are running, or to run a configured backup or service check.
---

# WorkDeck AI Skill

**WorkDeck** (`F:\Programming\blood\Projects\workdeck\WorkDeck.exe`) is a native Windows project
control panel and tray guard for `F:\Programming`. It exposes a JSON CLI (`WorkDeck.exe ai ...`)
that routes live service/port/backup requests through `<APPDATA>\WorkDeck\inbox\` when the GUI/tray
app is running.

## Commands

Run from PowerShell (note: `WorkDeck.exe` is a `/SUBSYSTEM:WINDOWS` binary, so in Windows PowerShell 5.1
pipe to `Out-String` or pass `--out <file>` so PowerShell waits for stdout):

```powershell
$wd = "F:\Programming\blood\Projects\workdeck\WorkDeck.exe"

# ---- v1: Workspace Radar & Handoffs (read-only) ----
& $wd ai status --fresh | Out-String
& $wd ai projects | Out-String                 # add --all or --group Trading|Epicenter|Platform|Blood
& $wd ai project --name apex-compass | Out-String
& $wd ai waiting | Out-String                  # add --include-snoozed
& $wd ai risks | Out-String
& $wd ai claims | Out-String
& $wd ai rescan | Out-String
& $wd ai startup status | Out-String           # or on / off

# ---- v2: Live Ports, Services, Logs & Local Backups ----
& $wd ai ports | Out-String                    # live 127.0.0.1 TCP probe + conflict detection
& $wd ai services | Out-String                 # configured services + live runtime status
& $wd ai start --id <service-id> | Out-String  # starts a configured service (requires GUI for managed)
& $wd ai stop --id <service-id> | Out-String   # stops a configured service safely
& $wd ai restart --id <service-id> | Out-String
& $wd ai logs --id <service-id> --lines 40 | Out-String
& $wd ai backup | Out-String                   # runs all enabled backup targets (or --id <target>)
```

## Safety notes

- Output is always JSON with `ok: true|false`. Pass `--out <path>` to save JSON to a file.
- `start`, `stop`, `restart`, and `backup` operate **only** on targets explicitly configured in
  `%APPDATA%\WorkDeck\services.json` and `backups.json` — never arbitrary commands.
- Local backups always exclude `.env*`, `secrets/`, `*.key`, `*.pem`, `*service-account*.json`,
  `.git/`, and `node_modules/`.
