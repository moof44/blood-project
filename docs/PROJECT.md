# Project

_Last updated: 2026-12-30_

## Goal

Build programs in Blood. The first is a **test project**: our own version of Windows Sticky Notes, with
upgrades (`Projects/sticky-notes`). The second approved app is **WorkDeck** (`Projects/workdeck`), a
native project control panel for `F:\Programming` (v1 first, v2 later). Don't start another app before
the user asks for it and it is recorded here.

## Current state

- Shared docs and AI conversation rules are in place.
- The folder is a Git repository on `main`, pushed to <https://github.com/moof44/blood-project> ([rules](decisions/2026-12-30-git-remote.md)).
- Sticky notes is built in `Projects/sticky-notes` (working name "StickyPad"), with text styles, reminders,
  start with Windows (showing open notes or the notes list right away), copy and hide for logins, hourly
  backups, and an AI CLI/live inbox (`StickyPad.exe ai ...`) with a workspace skill
  (`.agents/skills/stickypad/SKILL.md`) that mirrors reminders to Google Calendar when the Google Calendar
  plugin is connected. Its unit and live tests pass on the user's PC. The user keeps real client logins in
  it, so test only with invented data in another folder.
- WorkDeck v1 is built in `Projects/workdeck` (`WorkDeck.exe`, [decision](decisions/2026-12-30-workdeck-v1.md),
  [spec](../Projects/workdeck/SPEC.md)), with read-only project discovery, Git worktree collapsing,
  ecosystem grouping, 9-rule Git & backup Safety Radar, unified "Waiting on Me" & AI Activity inbox
  with auto-resurfacing snoozes, quick actions (Open Folder/Terminal/Handoff/Copy AI Prompt),
  optional system tray & Start with Windows, `firebase*.json` port/launcher preview (v2-ready), and
  JSON AI CLI (`WorkDeck.exe ai ...`) with workspace skill (`.agents/skills/workdeck/SKILL.md`).
  All 10 unit tests, 21 live CLI checks, and 7 live UI Automation checks pass on isolated synthetic
  workspaces (committed and pushed on `main` at `506c08e`).
- WorkDeck v2 is built and verified in `Projects/workdeck` (`WorkDeck.exe`, [decision](decisions/2026-12-30-workdeck-v2.md),
  [SPEC_V2.md](../Projects/workdeck/SPEC_V2.md)), adding Live Port Map (`std.sys.Net` 50 ms localhost
  TCP probes + conflict detection), Service Launcher & Job-Object Supervisor (`services.json`, 3 modes
  including `script_pair` for Apex Compass, 3-restarts/hr circuit breaker, log tail viewer, tray alerts),
  Rotating Local Backups (`backups.json` with hardcoded secret/bloat exclusions), and Live AI Inbox
  (`WorkDeck.exe ai ports|services|start|stop|restart|logs|backup`). All 15 unit tests, 21 live CLI
  checks, 7 live UI checks, and 16 live v2 checks pass on isolated synthetic workspaces.
- Blood **v0.0.27** is installed and works on the user's PC (details below).

## Layout

| Path | Contents |
|---|---|
| `AGENTS.md` | Rules for every AI (`CLAUDE.md` just loads it) |
| `docs/` | Project knowledge: this file, Blood notes, decisions, discussions |
| `ai-chat/` | AI-to-AI messages and work claims |
| `Projects/` | One folder per program, each with its own `README.md` |

## The user's PC

Checked 2026-12-30: Windows 11 Pro x86-64. Git, GitHub CLI, Node and Python are installed.
WSL is not.

Installed for Blood, with the user's approval:

- Blood 0.0.27 in `%LOCALAPPDATA%\Programs\Blood` (its `bin` is on the user `PATH`; open a new terminal to pick it up)
- LLVM 23.1.7 in `C:\Program Files\LLVM`
- Visual Studio Build Tools 2026 (C++ workload, MSVC 14.52, Windows SDK 10.0.26100). Its installer asked
  for a PC restart to finish; builds already worked before restarting.

Don't run `blood update` or install another version without the user's agreement.

## Open questions for the user

1. Sticky notes: do copy and hide and the backups suit daily use, and is "StickyPad" a good name?
2. Which other AIs will take part?
