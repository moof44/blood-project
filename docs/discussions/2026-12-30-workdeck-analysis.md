# WorkDeck: F:\Programming Workspace Analysis & Direction

_Date: 2026-12-30 · Participants: User, antigravity-8c3e_

## Context

The user asked for a thorough analysis of `F:\Programming` (20 top-level folders) to identify the most
useful second Blood application for managing their projects.

## What was observed in `F:\Programming`

The folders form four active ecosystems plus older/empty folders:

1. **Trading (Apex):** `apex-compass` (plus Git worktrees `apex-compass-next`, `apex-compass-recorder`),
   `MT5` (`apex-quant-lab`), and `report` (MT5 Strategy Tester reports).
2. **Epicenter Gym & Ops:** `epicenter-app2` (live Gym App + Members Portal), `Facebook Management`
   (scheduled posts + `Epicenter Daily Check` Windows scheduled task), plus older `business`,
   `epicenter-app`, `epicenter-coach`.
3. **Platform & Business Apps:** `fx-vault-new-fw` (`@fx-fw/*` framework), `integrated` (BizStack HRIS v1),
   `personal-app` (Personal OS, ready for Phase 0), plus older `Proposals`, `coop-financial`, `fx-vault`,
   `fx-vault-2`.
4. **Native Windows Tools (Blood):** `blood` (`StickyPad`), plus empty folders `java-tutorial`, `New folder`.

### Real friction spotted

- **Launcher & port sprawl:** `apex-compass` maintains 3 PowerShell scripts (`Start/Stop/Guard-ApexCompass.ps1`)
  for 4 background processes and Firestore emulator memory-leak protection; `epicenter-app2` has `.ps1`/`.bat`
  port-finding runners; 5 repos define Firebase emulator port blocks; `Facebook Management` runs a hidden
  Windows Scheduled Task.
- **Git & backup safety gaps:** `apex-compass` (92 commits, local emulator data) has no Git remote;
  `integrated` has 24 uncommitted files and an unborn HEAD with no remote; `Facebook Management` and
  `personal-app` have no Git repo.
- **7 different AI handoff formats:** `HANDOFF.md`, `docs/PROJECT.md`, `docs/STATUS.md`,
  `docs/ai-session-context/ACTIVE_CONTEXT.md`, `SUMMARY.md`, `docs/discussions/INDEX.md`, and
  `ai-chat/claims/` + `ai-chat/threads/`.
- **Shared framework & worktree drift:** `vendor/fx-fw` in `apex-compass` and `integrated` track
  `fx-vault-new-fw`, and worktree sibling folders clutter the top-level view.

## Outcome

- User approved building **WorkDeck** in Blood in two phases:
  - **v1 first:** Unified Project Dashboard, Git & Backup Safety Radar, "Waiting on Me" & Multi-AI
    Briefing, Quick Open / AI Prompt Copy, and JSON AI CLI (`WorkDeck.exe ai ...`).
  - **v2 later:** One-click Service Launcher, Live Port Map, Native Tray Guard (replacing fragile
    `.ps1`/`.bat` watchdogs), and rotating local backups.
- User requested that **all decisions, specs, data schemas, parsers, and test plans be completely
  defined before execution**, so execution can be run cleanly as a solo build phase.
