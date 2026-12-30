# WorkDeck — Technical Specification & Execution Blueprint

_Status: Specification complete — ready for solo v1 execution (no `.blood` source files created yet)._
_Target toolchain: Blood v0.0.27 on Windows 11 x86-64._
_Decision record: [2026-12-30-workdeck-v1.md](../../docs/decisions/2026-12-30-workdeck-v1.md)._

---

## 1. Product Summary

**WorkDeck** is a lightweight native Windows desktop control panel (with optional system tray and JSON AI
CLI) for managing all projects inside a workspace root (default: `F:\Programming`).

- **v1 (Build Now — Read-Only Radar & Briefing):**
  1. Auto-discovers projects, collapses Git worktrees under their parent repo, groups by ecosystem, and
     separates active vs. archived/empty folders.
  2. **Git & Backup Safety Radar:** flags missing Git repos, unborn HEADs with uncommitted files, missing
     remotes, dirty working trees, unpushed commits, stale AI claims, and `@fx-fw/*` submodule drift.
  3. **Unified "Waiting on Me" & AI Activity Inbox:** aggregates open questions, admin tasks, dated
     deadlines, active AI claims (`ai-chat/claims/`), open AI threads (`ai-chat/threads/`), and open
     discussions (`docs/discussions/INDEX.md`) across every project into one view, with per-item snooze.
  4. **Quick Actions:** Open Folder (Explorer), Open Terminal (Windows Terminal / PowerShell), Open
     Handoff File, Copy AI Kickoff Prompt, Pin/Archive toggle, Refresh (`F5`/`Ctrl+R`).
  5. **Read-Only Port & Script Discovery (v2-ready):** extracts configured Firebase emulator ports and
     known launcher scripts so v1 displays them and v2 can execute/monitor them.
  6. **AI CLI (`WorkDeck.exe ai ...`)** + workspace skill `.agents/skills/workdeck/SKILL.md`.
- **v2 (Build Later — Service Launcher, Port Map & Tray Guard):**
  - Declarative service profiles (`services.json`), one-click Start/Stop/Restart, live TCP port probe,
    memory/health watchdog (replacing `Guard-ApexCompass.ps1` and `.bat` runners), tray menu & alerts,
    rotating local backups of non-Git/local-only data, and live AI inbox (`inbox/`).

---

## 2. Hard Safety & Privacy Invariants

1. **Zero mutations inside scanned projects (v1):** WorkDeck v1 NEVER creates, writes, renames, deletes,
   stages, commits, or pushes anything inside `WORKDECK_ROOT`. All project access is strictly read-only.
2. **Never read secrets:** WorkDeck NEVER opens `.env`, `.env.*`, `secrets/`, `*.key`, `*.pem`, `*.p12`,
   `*service-account*.json`, or credential files.
3. **Test isolation:** Every automated test (unit and live) MUST set `WORKDECK_DIR`, `WORKDECK_ROOT`, and
   `WORKDECK_RUN_KEY` to temporary directories/keys. Tests NEVER scan `F:\Programming` or touch real
   `%APPDATA%\WorkDeck` or real Windows startup registry keys.
4. **Never overwrite corrupt config:** If `config.json` fails JSON decode, rename it to
   `config.corrupt-<epoch>.json`, load defaults in memory, and display a clear warning banner.
5. **Subprocess safety:** Every `git` call uses `std.sys.Process.run_status` with a **3-second timeout**
   (`3_000_000_000` ns) and `in_dir(project_path)`. Because stdio is captured (not inherited), Blood v0.0.27
   automatically passes `CREATE_NO_WINDOW` on Windows—no console windows flash.

---

## 3. Data Directory & File Schemas (`%APPDATA%\WorkDeck\`)

| File | Purpose |
|---|---|
| `config.json` | Versioned user preferences (workspace root, per-project group/pin/archive overrides, snoozed waiting items, window geometry, tray setting) |
| `snapshot.json` | Last completed scan result; rendered immediately on app startup and reused by CLI when `< 60s` old |
| `app.lock` | Single-instance lock file (`std.sys.Fs.lock` exclusive non-blocking) |
| `show-main` | Sentinel file written by a second launch to tell the running GUI instance to raise its window |

### 3.1 `config.json` (Schema v1)

```json
{
  "version": 1,
  "root_dir": "F:\\Programming",
  "idle_archive_days": 45,
  "window_w": 1080.0,
  "window_h": 720.0,
  "window_x": 0.0,
  "window_y": 0.0,
  "window_placed": false,
  "minimize_to_tray": false,
  "overrides": [
    { "name": "epicenter-app", "group": "Epicenter", "state": "archived" }
  ],
  "snoozed": [
    { "key": "blood|docs/PROJECT.md|Which other AIs will take part?", "file_mtime_s": 1798624000 }
  ]
}
```

- `overrides[i].state`: `""` (auto), `"pinned"` (always Active), `"archived"` (always Archive).
- `snoozed`: a waiting item stays snoozed only while its source file's `modified` timestamp (`file_mtime_s`)
  matches; if the source file is later edited, the item automatically resurfaces!

### 3.2 `snapshot.json` (Schema v1)

Holds `version: 1`, `root_dir: str`, `scanned_at_s: i64`, `fx_fw_head: str`, `projects: Vec<Project>`,
`summary: Summary`.

---

## 4. Core Domain Model (`model.blood`)

All types derive `std.Json` and `Eq` (and `Copy` on small enums) so they serialize cleanly for
`snapshot.json` and `WorkDeck.exe ai ...`.

### 4.1 Enums

- `Ecosystem`: `Trading`, `Epicenter`, `Platform`, `Blood`, `Other`
- `ProjectState`: `Active`, `Archived`, `Empty`
- `RepoKind`: `GitRepo`, `Worktree`, `NoGit`
- `RiskLevel`: `Ok`, `Warn`, `Critical`
- `ViewTab`: `Overview`, `Waiting`, `Risks`, `AiActivity`, `Archive`

### 4.2 Core Structs

- `GitInfo`:
  - `kind: RepoKind`
  - `branch: str` (empty when unborn or NoGit)
  - `unborn_head: bool` (true when `.git` exists but `HEAD` has no commits yet, e.g. `integrated`)
  - `remote_url: str` (empty when no `origin` remote)
  - `dirty_count: u64` (lines in `git status --porcelain`)
  - `ahead: u64`, `behind: u64` (from `git rev-list --left-right --count @{u}...HEAD`)
  - `has_upstream: bool`
  - `commit_count: u64`
  - `last_commit_s: i64`, `last_commit_msg: str`
  - `head_sha: str` (short 7-char or full 40-char SHA, used for `fx-fw` comparison)
  - `fx_fw_pinned_sha: str` (non-empty when `vendor/fx-fw` submodule exists)
  - `fx_fw_behind: bool` (true when `fx_fw_pinned_sha` != local `fx-vault-new-fw` `head_sha`)
  - `fx_fw_dirty: bool` (true when `git submodule status` prefix is `+` or `-`)
  - `error: str` (non-empty only if `git` timed out or failed unexpectedly)
- `WorktreeInfo`:
  - `name: str`, `path: str`, `branch: str`, `dirty_count: u64`, `last_commit_s: i64`, `last_commit_msg: str`
- `RiskItem`:
  - `project: str`, `level: RiskLevel`, `code: str`, `message: str`
- `WaitingItem`:
  - `key: str` (`"<project>|<rel_file>|<text>"`)
  - `project: str`, `source_file: str`, `section: str`, `text: str`
  - `date_hint: str` (e.g. `"January 1"`, `"By January 12"`, or `""`)
  - `file_mtime_s: i64`, `snoozed: bool`
- `ClaimInfo`:
  - `project: str`, `file: str`, `agent: str`, `time_raw: str`, `task: str`, `paths: Vec<str>`, `stale: bool`
- `ThreadInfo`:
  - `project: str`, `topic: str`, `latest_file: str`, `from: str`, `to: str`, `msg_type: str`, `time_raw: str`
- `PortInfo` (v2-ready):
  - `service: str` (`"auth"`, `"firestore"`, `"functions"`, `"storage"`, `"hosting"`, `"ui"`, `"hub"`, `"logging"`, `"web"`), `port: u64`, `source: str` (e.g. `"firebase.hris.json"`)
- `HealthNote`:
  - `source: str` (e.g. `"guard.log"`, `"data/STATUS.md"`), `level: RiskLevel`, `message: str`, `mtime_s: i64`
- `Project`:
  - `name: str`, `path: str`, `ecosystem: Ecosystem`, `state: ProjectState`, `pinned: bool`, `archived: bool`
  - `entry_count: u64`, `last_activity_s: i64`
  - `git: GitInfo`
  - `worktrees: Vec<WorktreeInfo>`
  - `risk_level: RiskLevel`, `risks: Vec<RiskItem>`
  - `status_summary: str`
  - `handoff_file: str` (primary handoff relative path, e.g. `"HANDOFF.md"` or `"docs/PROJECT.md"`)
  - `ai_files: Vec<str>` (detected entry docs: `AGENTS.md`, `CLAUDE.md`, `GEMINI.md`, `AI_INDEX.md`, etc.)
  - `waiting: Vec<WaitingItem>`
  - `claims: Vec<ClaimInfo>`
  - `open_threads: Vec<ThreadInfo>`
  - `health_notes: Vec<HealthNote>`
  - `ports: Vec<PortInfo>`
  - `scripts: Vec<str>` (detected launcher scripts in `tools/` or `scripts/`, e.g. `tools/Start-ApexCompass.ps1`)
  - `ai_prompt: str` (generated one-click kickoff prompt)

---

## 5. Exact Discovery, Classification & Risk Rules

### 5.1 Folder Discovery & Worktree Collapsing (`scanner.blood`)

1. List top-level entries of `root_dir` via `std.sys.Fs.list(root_dir)`. Keep only `e.kind is .Dir` and ignore
   dot-folders (`.git`, `.vscode`, etc.). Sort alphabetically (case-insensitive).
2. **Pass 1 — Detect worktrees before grouping:**
   - For each directory `D`, check if `<D>\.git` exists and `Fs.stat(<D>\.git).kind is .File`.
   - If so, read its text (first line). If it starts with `gitdir:`, extract the parent repo folder name:
     - Example: `gitdir: F:/Programming/apex-compass/.git/worktrees/apex-compass-next`
     - Normalize `\` to `/`, split on `/.git/worktrees/`, take the last path segment before `/.git/worktrees/`
       (`apex-compass`).
     - Attach `D` as a `WorktreeInfo` under parent project `apex-compass` (if that parent exists in `root_dir`;
       otherwise display `D` as a top-level project with `RepoKind.Worktree`).
3. **Pass 2 — Empty & Activity Check:**
   - List immediate entries of `D`. If `0` entries → `ProjectState.Empty`, skip git/handoff scanning.
   - Compute `last_activity_s` = max of `git.last_commit_s`, top-level `Fs.stat(D).modified`, and primary
     handoff file's `modified` timestamp.
4. **Pass 3 — Ecosystem Auto-Classification (when not overridden in `config.json`):**
   Evaluated in order (case-insensitive on folder name + detected markers):
   - `Blood`: name == `"blood"`, OR `package.blood` exists at root, OR `Projects/` contains a `package.blood`.
   - `Trading`: name contains `"apex"`, `"mt5"`, or `"report"`, OR contains `.mq5` files / `Approved_Gold_Portfolio/`.
   - `Epicenter`: name contains `"epicenter"`, `"facebook"`, or `"business"`.
   - `Platform`: name contains `"fx-vault"`, `"fx-fw"`, `"integrated"`, `"personal-app"`, `"coop"`, `"proposal"`,
     OR `package.json` contains `@fx-fw/`.
   - Otherwise: `Other`.
5. **Pass 4 — Active vs. Archived State:**
   - If `config.overrides` says `"pinned"` → `Active` (`pinned = true`).
   - Else if `config.overrides` says `"archived"` → `Archived` (`archived = true`).
   - Else if `entry_count == 0` → `Empty`.
   - Else if `now_s - last_activity_s > idle_archive_days * 86400` (default 45 days) AND `dirty_count == 0` AND
     no waiting/claims/open threads → `Archived`.
   - Else → `Active`.
   - *Verified against current `F:\Programming` (2026-12-30):* Active = `apex-compass` (with `next` & `recorder`
     worktrees collapsed inside), `blood`, `epicenter-app2`, `Facebook Management`, `fx-vault-new-fw`,
     `integrated`, `MT5`, `personal-app`, `report`. Archived = `business`, `coop-financial`, `epicenter-app`,
     `epicenter-coach`, `fx-vault`, `fx-vault-2`, `Proposals`. Empty = `java-tutorial`, `New folder`.

### 5.2 Git & Backup Safety Radar Rules

Evaluated for every `Active` project (archived/empty projects are reported as `Ok` unless they have dirty
uncommitted files, which yields `Warn`):

| Risk Code | Level | Exact Condition | Message Template |
|---|---|---|---|
| `UNBORN_DIRTY` | **Critical** | `git.kind is .GitRepo` && `git.unborn_head` && `git.dirty_count > 0` | `"Git initialized with no commits yet (${dirty} uncommitted files)"` |
| `NO_REMOTE` | **Critical** | `git.kind is .GitRepo` && `!git.unborn_head` && `git.remote_url.is_empty()` | `"${commits} local commits with no Git remote configured"` |
| `NO_GIT_NO_BACKUP` | **Critical** | `git.kind is .NoGit` && `!has_recent_backup_48h` && `name != "report"` | `"Not a Git repository and no backup from the last 48h"` |
| `NO_GIT_BACKUP_OK` | **Warn** | `git.kind is .NoGit` && `has_recent_backup_48h` | `"Not a Git repository (recent backup found in backups/)"` |
| `DIRTY_WORKTREE` | **Warn** | `git.dirty_count > 0` (on main repo or any attached worktree) | `"${dirty} uncommitted file(s)"` |
| `UNPUSHED` | **Warn** | `git.ahead > 0` | `"${ahead} commit(s) not pushed to remote"` |
| `FX_FW_BEHIND` | **Warn** | `git.fx_fw_behind` || `git.fx_fw_dirty` | `"vendor/fx-fw submodule differs from local fx-vault-new-fw HEAD"` |
| `STALE_CLAIM` | **Warn** | Any `ClaimInfo` with `stale == true` (> 3 hours old) | `"AI claim by ${agent} is older than 3 hours"` |
| `HEALTH_ALERT` | **Warn** | Any `HealthNote` with `level != .Ok` (`ALERT:` in `guard.log` or `PROBLEM:` in `data/STATUS.md`) | `"${source}: ${message}"` |

- `has_recent_backup_48h`: true if `<project>\backups\` exists and contains at least one file whose `modified`
  timestamp is within the last 48 hours (`now_s - mtime_s <= 172800`).
- `Project.risk_level` = highest severity among its `risks` (`Critical > Warn > Ok`).

---

## 6. Exact Handoff, AI Claims & Port Parsers

### 6.1 Handoff & "Waiting on Me" Parsers (`handoff.blood`)

All parsers are pure functions `(project_name: str, rel_file: str, text: str, mtime_s: i64) -> ParsedHandoff`.
Each project is checked for these known files (in priority order; multiple may contribute):

1. **`HANDOFF.md`** (e.g. `Facebook Management`):
   - `status_summary`: first non-empty line under `## Facebook now` or the `**Last update:**` line.
   - Extracts list items (`- `, `* `, `1. `) under headings containing (case-insensitive):
     - `"waiting for the admin"` / `"waiting on"` → section `"Waiting on Admin"`
     - `"next actions"` → section `"Next Actions"` (limit top 5 so the inbox stays scannable)
     - `"open questions"` → section `"Open Questions"`
2. **`docs/PROJECT.md`** (e.g. `blood`):
   - `status_summary`: first bullet under `## Current state`.
   - Extracts items under headings containing `"open questions"`.
3. **`docs/STATUS.md`** (e.g. `personal-app`):
   - `status_summary`: first non-empty line under `## Phase`.
   - Extracts items under headings containing `"next steps"` or `"open"`.
4. **`docs/ai-session-context/ACTIVE_CONTEXT.md`** (e.g. `epicenter-app2`):
   - `status_summary`: value after `**Status**:` (or first line under `## 1.`).
   - Extracts items under headings containing `"next steps"` or `"waiting"` or `"open"`.
5. **`SUMMARY.md`** (e.g. `integrated`):
   - `status_summary`: line containing `**Phase:**` under `## Current Status` / `## 3. Current Status`.
   - Extracts items under headings containing `"open"` or `"in discussion"` if present.
6. **`docs/discussions/INDEX.md`** (e.g. `personal-app`):
   - Parses Markdown table rows `| id | topic | state | waiting_on | last_msg |`.
   - If trimmed lowercase `state` is `"open"` or `"needs-owner"`:
     - Adds a `ThreadInfo` (with `msg_type = state`, `to = waiting_on`).
     - If `state == "needs-owner"`, also adds a `WaitingItem`!
7. **`ai-chat/claims/*.md`** (e.g. `blood`):
   - Ignores `README.md`.
   - Parses `agent:`, `time:`, `task:`, and indented `- <path>` lines under `paths:`.
   - Parses ISO-8601 `time:` (`YYYY-MM-DDTHH:MM:SS...`) to UTC epoch; marks `stale = (now_s - claim_s > 10800)`
     (3 hours, matching `ai-chat/README.md`).
8. **`ai-chat/threads/<topic>/*.md`** (e.g. `blood`):
   - Lists subdirectories of `ai-chat/threads/`.
   - In each topic folder, lists `.md` files and picks the lexicographically last filename
     (`YYYYMMDD-HHMMSS-<agent>.md`).
   - Parses YAML frontmatter (`--- ... ---`) for `from:`, `to:`, `type:`, `time:`.
   - If `type` != `"close"`, records an open `ThreadInfo`.
9. **Health Peeks (read-only, last 4 KB max):**
   - `data/local/logs/guard.log` (`apex-compass`): checks the last 10 lines; records most recent `ALERT:` or
     `error:` line if within the last 72 hours.
   - `data/STATUS.md` (`Facebook Management`): checks for any line containing `PROBLEM:` or `**URGENT:**`.
10. **Date Hint Extraction (pure helper):**
    - Scans each waiting item's text for month names (`January`..`December`, `Jan`..`Dec`) followed by a day
      number (e.g. `"January 1"`, `"By January 12"`, `"Jan 10"`), storing the matched phrase in `date_hint`
      so the UI can display an amber date pill.

### 6.2 AI Kickoff Prompt Generator (`handoff.blood`)

Given detected `ai_files` (ordered: `AGENTS.md`, `HANDOFF.md`, `CLAUDE.md`, `AI_INDEX.md`, `docs/PROJECT.md`,
`docs/STATUS.md`, `docs/ai-session-context/ACTIVE_CONTEXT.md`, `SUMMARY.md`, `ai-chat/README.md`):
- Generates a crisp, ready-to-paste prompt:
  `"Project: <name> (<path>). Before making changes, read: <comma-separated detected entry files>."`
  Plus `" Check ai-chat/claims/ and open threads first."` when `ai-chat/README.md` exists.
  Plus `" Note: <dirty_count> uncommitted file(s) currently in working tree."` when dirty.

### 6.3 Port & Launcher Script Detector (`ports.blood` — v2-ready)

- Scans root for `firebase.json` and `firebase.*.json` (e.g. `firebase.hris.json`).
- Uses `std.json.Cursor` (no brittle regex!) to read `emulators.{auth,firestore,functions,storage,hosting,ui,hub,logging}.port`.
- Also checks `tools/` and `scripts/` for `.ps1` / `.bat` launcher scripts (`Start-*.ps1`, `Stop-*.ps1`,
  `Guard-*.ps1`, `run-app.ps1`, `start-*.bat`, `install_daily_check.ps1`) and records their relative paths.

---

## 7. UI Specification (`view.blood`)

### 7.1 Visual Direction

- Clean, calm light theme (matching Windows 11 & StickyPad's native feel):
  - App background `#F5F6F8`, surface cards `#FFFFFF`, sidebar `#ECEFF3`, subtle borders `#D8DEE6`.
  - Primary accent `#0F6CBD` (deep slate-blue), text `#1B2430`, muted `#5A6675`.
  - Semantic status pills (always high-contrast background + ink):
    - `Critical`: bg `#FDE8E8`, ink `#B42318`
    - `Warn`: bg `#FEF3C7`, ink `#92400E`
    - `Ok`: bg `#E6F4EA`, ink `#137333`
    - Ecosystem pills: subtle tinted badges (`Trading`, `Epicenter`, `Platform`, `Blood`, `Other`).
- Remember confirmed `docs/BLOOD.md` UI rules:
  - Every `button_box` style MUST explicitly specify `bg` (otherwise Blood draws it white).
  - `v.text` and `v.text_box` do not paint `bg`—wrap pill text in a `row` with `bg` and `radius`.
  - A child `on_click` inside an `on_input` area receives clicks cleanly.

### 7.2 Window Layout (`1080 × 720`, min `820 × 540`)

```text
+---------------------------------------------------------------------------------------------------+
| WorkDeck   [9 Active]  [3 Risks]  [11 Waiting]  [0 Claims]     [ Search Ctrl+F       ]  [Refresh] |
+--------------------+-------------------------------------+----------------------------------------+
| VIEWS              | PROJECT LIST / INBOX                | SELECTED PROJECT INSPECTOR             |
| > Overview (9)     |  +-------------------------------+  | apex-compass                 [Trading] |
|   Waiting on Me(11)|  | apex-compass       [CRITICAL] |  | F:\Programming\apex-compass            |
|   Safety Radar (4) |  | main · 4 dirty · NO REMOTE    |  |                                        |
|   AI Activity (1)  |  | Worktrees: next, recorder     |  | [Open Folder] [Terminal] [Handoff]     |
|   Archive/Empty(9) |  +-------------------------------+  | [Copy AI Prompt] [Archive]             |
|                    |  +-------------------------------+  |                                        |
| ECOSYSTEMS         |  | epicenter-app2         [WARN] |  | GIT & SAFETY                           |
|   All              |  | master · 2 dirty · origin OK  |  | ! 92 local commits, no remote          |
|   Trading          |  +-------------------------------+  | ! 4 uncommitted files                  |
|   Epicenter        |  ...                                | Worktrees: apex-compass-next (clean)   |
|   Platform         |                                     |            apex-compass-recorder (cln) |
|   Blood            |                                     |                                        |
|                    |                                     | STATUS & WAITING ON ME                 |
| [x] Start w/ Win   |                                     | ...                                    |
| [ ] Min to tray    |                                     | DETECTED PORTS (v2 preview)            |
| Last scan: 18:52   |                                     | Auth 9199 · Firestore 8180 · UI 4100   |
+--------------------+-------------------------------------+----------------------------------------+
```

- When **Waiting on Me** tab is active: main panel shows all unsnoozed `WaitingItem`s grouped by project
  (with date pills, source filename, `[Open File]`, and `[Snooze]` button; toggle at bottom to show snoozed).
- When **Safety Radar** tab is active: main panel lists all `Critical` risks first, then `Warn` risks, each
  clicking through to select that project in the right inspector.
- When **AI Activity** tab is active: shows all active `ClaimInfo`s (with stale warning if > 3h) and all
  open `ThreadInfo`s across every repo.
- **Scanning progress bar:** while incremental scan is running, the top bar shows `Scanning 6/20: epicenter-app2...`
  and updates cards live as each folder finishes.
- **Keyboard shortcuts:** `Ctrl+F` (focus search), `F5` / `Ctrl+R` (rescan), `Ctrl+1..5` (switch tabs),
  `Escape` (clear search).

---

## 8. AI CLI Specification (`cli.blood`)

Command format: `WorkDeck.exe ai <subcommand> [flags]`

| Subcommand | Flags | JSON Output |
|---|---|---|
| `status` | `[--fresh] [--out <file>]` | `{ ok, root_dir, scanned_at_s, active, archived, empty, critical_count, warn_count, waiting_count, claim_count, open_thread_count }` |
| `projects` | `[--all] [--group <eco>] [--fresh] [--out <file>]` | `{ ok, projects: [ ... ] }` (default active only; `--all` includes archived/empty) |
| `project` | `--name <folder> [--fresh] [--out <file>]` | `{ ok, project: { ... } }` (full detail incl. worktrees, risks, waiting, claims, ports, ai_prompt) |
| `waiting` | `[--include-snoozed] [--fresh] [--out <file>]` | `{ ok, items: [ WaitingItem ... ] }` |
| `risks` | `[--fresh] [--out <file>]` | `{ ok, risks: [ RiskItem ... ] }` |
| `claims` | `[--fresh] [--out <file>]` | `{ ok, claims: [ ClaimInfo ... ], threads: [ ThreadInfo ... ] }` |
| `rescan` | `[--out <file>]` | Forces full fresh scan, saves `snapshot.json`, returns `status` JSON |
| `startup` | `[status\|on\|off] [--out <file>]` | `{ ok, startup: "on"\|"off"\|"blocked" }` |

- Exit code `0` on `ok: true`, exit code `1` on invalid arguments or error (always emits valid JSON with
  `ok: false, error: "..."`).
- `--fresh` forces a live scan; otherwise reuses `snapshot.json` if `now_s - scanned_at_s <= 60`.

---

## 9. Module Layout (`Projects/workdeck/`)

```text
Projects/workdeck/
├── package.blood          # deps (ui, ui.app, ui.tokens) + Windows FFI (shell32, user32, advapi32)
├── README.md              # user guide & commands
├── SPEC.md                # this document
├── model.blood            # pure data structs, enums, JSON derives
├── config.blood           # load/save config.json & snapshot.json, corrupt-file protection, snooze logic
├── git.blood              # read-only git runner (std.sys.Process) + pure output parsers
├── handoff.blood          # pure parsers for all 7 handoff formats, claims, threads, health, AI prompts
├── ports.blood            # pure firebase*.json port extractor + launcher script detector
├── scanner.blood          # folder discovery, worktree collapsing, risk scoring, incremental step scanner
├── app.blood              # pure Elm-style State, Msg, Job, update (filtering, sorting, scan state machine)
├── view.blood             # desktop UI layout, cards, badges, detail inspector, keyboard shortcuts
├── shell.blood            # Win32 ShellExecuteW wrapper (open folder, terminal, file, URL)
├── tray.blood             # Win32 system tray icon (distinct teal/blue icon) & click handling
├── startup.blood          # Win32 HKCU Run startup toggle (WORKDECK_RUN_KEY override for tests)
├── cli.blood              # WorkDeck.exe ai ... argument parser & JSON responses
├── main.blood             # single-instance lock, CLI vs GUI routing, ui.app.Runner wiring
└── live-tests/
    ├── helpers.ps1        # builds synthetic temp workspace (git repos, worktree, handoffs, claims)
    ├── cli.ps1            # verifies all WorkDeck.exe ai ... subcommands on synthetic workspace
    └── ui.ps1             # drives WorkDeck.exe via Windows UI Automation (tabs, search, cards, startup)
```

### FFI Symbols in `package.blood`

```blood
ffi: Ffi {
    symbols: [
        // Tray icon (same pattern as StickyPad)
        "Shell_NotifyIconW", "CreateWindowExW", "DestroyWindow", "DefWindowProcW",
        "SetWindowLongPtrW", "CreateIcon", "DestroyIcon", "workdeck_tray_proc",
        // Open folder / terminal / file / URL
        "ShellExecuteW",
        // Start with Windows
        "RegSetKeyValueW", "RegGetValueW", "RegDeleteKeyValueW", "GetModuleFileNameW"
    ]
    windows: Link { ld_flags: ["-Wl,/SUBSYSTEM:WINDOWS"], libs: ["user32", "shell32", "advapi32"] }
}
```

---

## 10. Solo Execution Milestones (v1)

Execute strictly in this order, running `blood test` after every milestone:

| Milestone | Files | Exit Criteria |
|---|---|---|
| **M1 — Scaffold & Core Data** | `package.blood`, `model.blood`, `config.blood` | `blood check` & unit tests pass for config defaults, round-trip JSON, corrupt config backup/recovery, snooze staleness |
| **M2 — Parsers (Pure)** | `git.blood` (parsers), `handoff.blood`, `ports.blood` | Unit tests pass on real-shaped fixtures for all 7 handoff formats, claims (>3h stale check), open/closed threads, worktree `gitdir:`, porcelain/ahead-behind/submodule parsing, `firebase*.json` ports, AI prompt generation |
| **M3 — Scanner & Risk Radar** | `git.blood` (runner), `scanner.blood` | Unit tests with synthetic temp dirs (via `std.r#test.TempDir` or fake services) verify discovery, worktree collapsing, ecosystem grouping, archive rules, all 9 risk rules, and incremental 1-step scanning |
| **M4 — AI CLI** | `cli.blood`, `main.blood` (CLI path), `startup.blood` | `WorkDeck.exe ai status/projects/project/waiting/risks/claims/rescan/startup` returns valid JSON on synthetic workspace |
| **M5 — Desktop UI & Shell Actions** | `app.blood`, `view.blood`, `shell.blood`, `tray.blood`, `main.blood` (GUI path) | `blood check`, `blood lint`, `blood test`, and `blood build workdeck.main -o WorkDeck.exe` all pass with 0 errors; GUI tested headless with `ui.Scene` + `ui.FakeShell` |
| **M6 — Live Verification & Skill** | `live-tests/*.ps1`, `.agents/skills/workdeck/SKILL.md`, `README.md` | All live CLI + UI Automation tests pass on synthetic workspace; manual read-only smoke test against `F:\Programming` verified |

---

## 11. v2 Architecture Preview (Do Not Build in v1)

Designed now so v1 models require zero breaking changes later:

1. **Service Profiles (`services.json` in `%APPDATA%\WorkDeck\`):**
   - Declarative entries for `Apex Compass` (`db` + `web` + `engine` + emulator memory check & 10-min export),
     `Epicenter Gym App`, `Epicenter Members Portal`, `BizStack (integrated)`, `Facebook Daily Check`, and
     `StickyPad`.
2. **Live Port Map (`ports.blood` extension):**
   - Non-blocking localhost TCP connect probe (`127.0.0.1:<port>`) via `std.sys.Net` (after a quick v2 spike
     test) to mark every port in `Project.ports` as `Listening` or `Free`.
3. **Process Supervisor & Tray Guard (`supervisor.blood`):**
   - Spawns/monitors managed services, logs stdout/stderr to `%APPDATA%\WorkDeck\logs\`, applies a circuit
     breaker (max 3 restarts/hour, matching `Guard-ApexCompass.ps1`), and shows tray alerts + sound on failure.
4. **Local Rotating Backups (`backup.blood`):**
   - Scheduled snapshots of configured non-Git / local-only directories (`apex-compass/data/local/emulator`,
     `Facebook Management/data`, `Facebook Management/content`), keeping the newest N verified backups.
5. **Live AI Inbox (`inbox/`):**
   - Same IPC folder mechanism as `StickyPad`, allowing `WorkDeck.exe ai start|stop|restart|ports|logs` to
     coordinate safely with the running tray supervisor.
