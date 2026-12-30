# WorkDeck

A lightweight native Windows project control panel for `F:\Programming`, written in Blood.

## Build, run, and test

```powershell
blood build workdeck.main -o WorkDeck.exe
blood test
blood check
blood lint
```

Live tests (isolated synthetic workspace, never touches `F:\Programming` or real Windows startup):

```powershell
powershell -ExecutionPolicy Bypass -File live-tests/cli.ps1
powershell -ExecutionPolicy Bypass -File live-tests/ui.ps1
```

## What v1 does

- **Project Map & Worktree Collapsing:** Scans `F:\Programming`, groups projects by ecosystem
  (`Trading`, `Epicenter`, `Platform`, `Blood`, `Other`), collapses Git worktrees (`apex-compass-next`,
  `apex-compass-recorder`) under their parent repo, and tucks archived/empty folders into **Archive / Empty**.
- **Git & Backup Safety Radar:** Flags missing Git repos without recent backups, unborn HEADs with
  uncommitted files, local repos with no Git remote, dirty trees, unpushed commits, `@fx-fw/*` submodule
  drift, stale AI claims (> 3 hours), and `guard.log` / `data/STATUS.md` alerts.
- **Unified "Waiting on Me" & AI Activity Inbox:** Aggregates open questions, admin tasks, dated
  deadlines, active AI claims (`ai-chat/claims/`), open threads (`ai-chat/threads/`), and open
  discussions (`docs/discussions/INDEX.md`) across all projects. Supports per-item **Snooze** (items
  automatically resurface if their source file is edited).
- **Quick Actions:** One-click **Open Folder**, **Terminal** (`wt.exe` / PowerShell), **Handoff**,
  **Copy AI Prompt**, and **Archive / Restore**.
- **Detected Ports & Launchers (v2 preview):** Reads `firebase*.json` emulator ports and `tools/` /
  `scripts/` launchers read-only so v2 can add Start/Stop/Port-Map/Tray Guard cleanly.
- **Optional System Tray & Start with Windows:** Minimize to tray and optional HKCU startup toggle.
- **JSON AI CLI (`WorkDeck.exe ai ...`):** `status`, `projects`, `project`, `waiting`, `risks`,
  `claims`, `rescan`, `startup` (see `.agents/skills/workdeck/SKILL.md`).

## Shortcuts

| Keys | Action |
|---|---|
| `Ctrl+F` | Focus search |
| `Ctrl+R` | Rescan workspace |
| `Ctrl+1` .. `Ctrl+5` | Switch views (Overview, Waiting, Risks, AI Activity, Archive) |
| `Escape` | Clear search |

## Safety guarantees

- **Strictly read-only** on every folder inside `F:\Programming`.
- Never reads `.env`, `secrets/`, keys, or credentials.
- Config & snapshot cache live in `%APPDATA%\WorkDeck\` (`config.json`, `snapshot.json`, `app.lock`).
  Tests override `WORKDECK_DIR`, `WORKDECK_ROOT`, and `WORKDECK_RUN_KEY`.

## Code

| File | Contents |
|---|---|
| `model.blood` | Domain structs, enums, summary calculation, JSON derives |
| `config.blood` | Versioned `config.json` & `snapshot.json` load/save, corrupt recovery, snoozes |
| `git.blood` | Read-only `git` runner (`std.sys.Process`) and pure output parsers |
| `handoff.blood` | Parsers for all 7 handoff formats, claims, threads, health notes, AI prompts |
| `ports.blood` | `firebase*.json` emulator port extractor and launcher script detector |
| `scanner.blood` | Folder discovery, worktree collapsing, risk radar, 1-project-per-tick incremental scanner |
| `app.blood` | Pure Elm-style state, messages, jobs, filtering, and sorting |
| `view.blood` | Desktop UI layout, sidebar, cards, badges, detail inspector, shortcuts |
| `shell.blood` | Windows `ShellExecuteW` helpers (Explorer, Terminal, default app) |
| `tray.blood` | Windows system tray icon (`workdeck_tray_proc`) |
| `startup.blood` | Start with Windows registry toggle (`WORKDECK_RUN_KEY` override for tests) |
| `cli.blood` | `WorkDeck.exe ai ...` argument parser and JSON response builder |
| `main.blood` | Single-instance lock, CLI vs GUI routing, `ui.app.Runner` event loop |

Full technical specification & v2 roadmap: [SPEC.md](SPEC.md).
