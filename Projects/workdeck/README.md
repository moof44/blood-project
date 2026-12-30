# WorkDeck

A lightweight native Windows project control panel and tray guard for `F:\Programming`, written in Blood.

## Build, run, and test

```powershell
blood build workdeck.main -o WorkDeck.exe
blood test
blood check
blood lint
```

Live tests (isolated synthetic workspaces, ephemeral ports, and test registry keys — never touches
real `F:\Programming`, real services, or real Windows startup):

```powershell
powershell -ExecutionPolicy Bypass -File live-tests/cli.ps1
powershell -ExecutionPolicy Bypass -File live-tests/ui.ps1
powershell -ExecutionPolicy Bypass -File live-tests/v2.ps1
```

## What it does

### v1 — Workspace Radar & Handoff Briefing (Read-Only)
- **Project Map & Worktree Collapsing:** Scans `F:\Programming`, groups projects by ecosystem
  (`Trading`, `Epicenter`, `Platform`, `Blood`, `Other`), collapses Git worktrees (`apex-compass-next`,
  `apex-compass-recorder`) under their parent repo, and tucks archived/empty folders into **Archive / Empty**.
- **Git & Backup Safety Radar:** Flags missing Git repos without recent backups, unborn HEADs with
  uncommitted files, local repos with no Git remote, dirty trees, unpushed commits, `@fx-fw/*` submodule
  drift, stale AI claims (> 3 hours), and `guard.log` / `data/STATUS.md` alerts.
- **Unified "Waiting on Me" & AI Activity Inbox:** Aggregates open questions, admin tasks, dated
  deadlines, active AI claims (`ai-chat/claims/`), open threads (`ai-chat/threads/`), and open
  discussions (`docs/discussions/INDEX.md`) across all projects, with auto-resurfacing **Snooze**.
- **Quick Actions:** One-click **Open Folder**, **Terminal** (`wt.exe` / PowerShell), **Handoff**,
  **Copy AI Prompt**, and **Archive / Restore**.

### v2 — Live Port Map, Service Launcher, Tray Guard & Local Backups
- **Live Port Map:** Natively probes `127.0.0.1:<port>` (`std.sys.Net.connect`, 50 ms timeout) across
  all discovered Firebase emulator and service ports, flagging `LISTENING`/`FREE` and port `CONFLICT`s.
- **Service Launcher & Job-Object Supervisor (`services.json`):** Start, Stop, Restart, Open URL, and
  view live log tails for configured services (`managed` via Windows Job Objects, `script_pair` for
  Apex Compass so Firestore save-before-stop stays intact, and `detached` for apps like StickyPad).
  Includes a 3-restarts/hour circuit breaker + tray balloon notification & alert sound on faults.
- **Rotating Local Backups (`backups.json`):** Scheduled and on-demand atomic snapshots of non-Git /
  local-only directories with hardcoded exclusions for secrets (`.env*`, `secrets/`, `*.key`, `*.pem`,
  `*service-account*.json`) and build/dependency bloat (`.git`, `node_modules`, etc.).
- **Live AI Inbox (`WorkDeck.exe ai ...`):** Full JSON CLI (`status`, `projects`, `project`, `waiting`,
  `risks`, `claims`, `rescan`, `startup`, `ports`, `services`, `start`, `stop`, `restart`, `logs`,
  `backup`) routing live operations through `%APPDATA%\WorkDeck\inbox\` when the GUI is running.

## Shortcuts

| Keys | Action |
|---|---|
| `Ctrl+F` | Focus search |
| `Ctrl+R` | Rescan workspace |
| `Ctrl+1` .. `Ctrl+5` | Overview, Waiting on Me, Safety Radar, AI Activity, Archive |
| `Ctrl+6` / `Ctrl+7` | Services / Ports & Backups |
| `Escape` | Clear search |

## Data & Configuration

Stored in `%APPDATA%\WorkDeck\` (`config.json`, `snapshot.json`, `services.json`, `backups.json`,
`logs/`, `backups/`, `inbox/`, `app.lock`). Tests override `WORKDECK_DIR`, `WORKDECK_ROOT`,
`WORKDECK_RUN_KEY`, and `WORKDECK_MUTE=1`.

Specifications: [SPEC.md](SPEC.md) (v1) · [SPEC_V2.md](SPEC_V2.md) (v2).
