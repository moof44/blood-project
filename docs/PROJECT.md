# Project

_Last updated: 2026-12-30_

## Goal

Build programs in Blood. The first is a **test project**: our own version of Windows Sticky Notes, with
upgrades. Don't start another app before the user asks for it and it is recorded here.

## Current state

- Shared docs and AI conversation rules are in place.
- The folder is a Git repository on `main`, pushed to <https://github.com/moof44/blood-project> ([rules](decisions/2026-12-30-git-remote.md)).
- Sticky notes is built in `Projects/sticky-notes` (working name "StickyPad"), with text styles, reminders,
  start with Windows (showing open notes or the notes list right away), copy and hide for logins, hourly
  backups, and an AI CLI/live inbox (`StickyPad.exe ai ...`) with a workspace skill
  (`.agents/skills/stickypad/SKILL.md`) that mirrors reminders to Google Calendar when the Google Calendar
  plugin is connected. Its unit and live tests pass on the user's PC. The user keeps real client logins in
  it, so test only with invented data in another folder.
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
