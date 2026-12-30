# WorkDeck v2 — Technical Specification & Execution Blueprint

_Status: Specification complete — ready for solo v2 execution (no v2 `.blood` code written yet)._
_Builds on: WorkDeck v1 (`506c08e`, all unit + live CLI + live UI tests passing)._
_Decision record: [2026-12-30-workdeck-v2.md](../../docs/decisions/2026-12-30-workdeck-v2.md)._

---

## 1. v2 Goals & Scope

WorkDeck v2 upgrades the v1 read-only dashboard into a **live local control center and tray guard**
with four cohesive features:

1. **Live Port Map (`port_probe.blood`):**
   - Native localhost TCP probing (`std.sys.Net.connect` to `127.0.0.1:<port>`, 50 ms timeout) across
     every port discovered in `Project.ports` plus every service's `health_ports`.
   - Detects **port conflicts** (two configured projects sharing the same port, e.g. `8080` or `9099`)
     and shows live **Listening / Free** badges in both the UI and `WorkDeck.exe ai ports`.
2. **One-Click Service Launcher & Tray Guard (`services.blood`, `supervisor.blood`):**
   - Declarative service catalog (`%APPDATA%\WorkDeck\services.json`, version 1) pre-seeded on first
     v2 run with profiles tailored to `F:\Programming`.
   - Supports **Start**, **Stop**, **Restart**, **Open URL**, and **View Log** from the new **Services**
     tab and project detail inspector.
   - Automatic crash recovery (circuit breaker: max 3 restarts per 60 minutes) + Windows tray balloon
     notification & alarm sound (`PlaySoundW` / `MessageBeep`, same proven Win32 calls as StickyPad)
     when a service faults or a backup fails.
3. **Rotating Local Backups (`backup.blood`):**
   - Declarative backup targets (`%APPDATA%\WorkDeck\backups.json`, version 1) for high-value non-Git
     or local-only folders (e.g. `apex-compass/data/local/emulator`, `Facebook Management/data`,
     `Facebook Management/content`).
   - Scheduled hourly/daily snapshots + one-click **Backup Now**, keeping the newest `keep` (default 8)
     verified copies, strictly excluding secrets (`.env*`, `secrets/`, `*.key`, `*.pem`, `*service-account*.json`).
4. **Live AI Inbox (`inbox/` + extended `WorkDeck.exe ai ...`):**
   - Extends `WorkDeck.exe ai` with `ports`, `services`, `start`, `stop`, `restart`, `logs`, and `backup`.
   - When WorkDeck GUI/tray is running, CLI routes commands through `<WORKDECK_DIR>/inbox/` (same proven
     IPC mechanism as StickyPad) so the live supervisor owns all child handles and UI state updates instantly.

---

## 2. Schemas (`%APPDATA%\WorkDeck\`)

### 2.1 `services.json` (Schema v1)

```json
{
  "version": 1,
  "services": [
    {
      "id": "apex-compass",
      "name": "Apex Compass",
      "project": "apex-compass",
      "mode": "script_pair",
      "cwd": "F:\\Programming\\apex-compass",
      "start_program": "powershell.exe",
      "start_args": ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "tools\\Start-ApexCompass.ps1"],
      "stop_program": "powershell.exe",
      "stop_args": ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "tools\\Stop-ApexCompass.ps1"],
      "health_ports": [5179, 8180, 9199],
      "open_url": "http://localhost:5179",
      "auto_restart": false,
      "oneshot": false
    },
    {
      "id": "epicenter-gym",
      "name": "Epicenter Gym App",
      "project": "epicenter-app2",
      "mode": "managed",
      "cwd": "F:\\Programming\\epicenter-app2",
      "start_program": "powershell.exe",
      "start_args": ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "scripts\\run-app.ps1", "-App", "gym-app", "-DefaultPort", "4200"],
      "health_ports": [4200],
      "open_url": "http://localhost:4200",
      "auto_restart": false,
      "oneshot": false
    },
    {
      "id": "epicenter-portal",
      "name": "Epicenter Members Portal",
      "project": "epicenter-app2",
      "mode": "managed",
      "cwd": "F:\\Programming\\epicenter-app2",
      "start_program": "powershell.exe",
      "start_args": ["-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "scripts\\run-app.ps1", "-App", "members-portal", "-DefaultPort", "4201"],
      "health_ports": [4201],
      "open_url": "http://localhost:4201",
      "auto_restart": false,
      "oneshot": false
    },
    {
      "id": "bizstack-hris",
      "name": "BizStack HRIS Emulators",
      "project": "integrated",
      "mode": "managed",
      "cwd": "F:\\Programming\\integrated",
      "start_program": "cmd.exe",
      "start_args": ["/c", "npx firebase emulators:start --project demo-integrated-hris-rules --config firebase.hris.json"],
      "health_ports": [8210, 9210, 4210],
      "open_url": "http://localhost:4210",
      "auto_restart": false,
      "oneshot": false
    },
    {
      "id": "fb-daily-check",
      "name": "Facebook Daily Check",
      "project": "Facebook Management",
      "mode": "managed",
      "cwd": "F:\\Programming\\Facebook Management",
      "start_program": "python.exe",
      "start_args": ["-X", "utf8", "scripts\\daily_check.py"],
      "health_ports": [],
      "open_url": "",
      "auto_restart": false,
      "oneshot": true
    },
    {
      "id": "stickypad",
      "name": "StickyPad",
      "project": "blood",
      "mode": "detached",
      "cwd": "F:\\Programming\\blood\\Projects\\sticky-notes",
      "start_program": "F:\\Programming\\blood\\Projects\\sticky-notes\\StickyPad.exe",
      "start_args": [],
      "health_ports": [],
      "open_url": "",
      "auto_restart": false,
      "oneshot": false
    }
  ]
}
```

- **Default seeding:** If `services.json` does not exist, WorkDeck generates default entries only for
  projects/paths that actually exist under `WORKDECK_ROOT` (so synthetic test workspaces start clean
  with empty `services: []` unless the test writes its own `services.json`!).
- **Corrupt protection:** Same rule as `config.json` (rename damaged `services.json` to
  `services.corrupt-<now_s>.json` and warn).

### 2.2 `backups.json` (Schema v1)

```json
{
  "version": 1,
  "dest_dir": "%APPDATA%\\WorkDeck\\backups",
  "targets": [
    {
      "id": "apex-emulator",
      "name": "Apex Compass Local DB",
      "source_dir": "F:\\Programming\\apex-compass\\data\\local\\emulator",
      "every_s": 3600,
      "keep": 8,
      "enabled": true
    },
    {
      "id": "fb-content",
      "name": "Facebook Content & Data",
      "source_dir": "F:\\Programming\\Facebook Management\\content",
      "every_s": 86400,
      "keep": 8,
      "enabled": true
    }
  ]
}
```

- **Secret & bloat exclusion list (hardcoded, non-overridable):**
  - Never copy directories named: `.git`, `node_modules`, `.venv`, `venv`, `dist`, `build`, `.next`,
    `__pycache__`, `secrets`, `target`, `.angular`.
  - Never copy files matching: `.env`, `.env.*`, `*.key`, `*.pem`, `*.p12`, `*service-account*.json`.

---

## 3. Core v2 Modules & Algorithms

### 3.1 Live Port Map (`port_probe.blood`)

- Pure data structs (`LivePort`, `PortConflict`, `PortMapSnapshot`) with `@derive(std.Json, Eq)`.
- `probe_localhost(port: u16) -> bool needs { std.sys.Net }`:
  - Connects to `SocketAddr.V4 { ip: Ipv4Addr { addr: 0x7f00_0001 }, port }` with `Timespec { sec: 0, nsec: 50_000_000 }` (50 ms).
  - Closes socket immediately via `std.sys.Net.close_quiet(move fd)` and returns `true`; returns `false` on `IoError`.
- **Non-blocking refresh:** Probing 15–20 unique ports takes `< 1s` worst case (and `< 10 ms` on Windows
  for listening ports, ~50 ms timeout only when closed). Probed **1 port per UI tick** during a port
  refresh (every 10 seconds when the Services or Ports view is open, or on demand via Refresh / CLI).
- **Conflict detection (pure):** Groups all configured ports by port number; any port configured by
  `>= 2` distinct active projects is flagged as `conflict: true` with `owners: Vec<str>`.

### 3.2 Process Supervisor & Circuit Breaker (`supervisor.blood`)

- **Runtime state per service (`ServiceStatus`):**
  - `Stopped`, `Starting`, `Running`, `Stopping`, `Completed` (for `oneshot: true`), `Faulted`.
  - Tracks `pid: u32`, `started_s: i64`, `last_exit_code: i32`, `restart_times: Vec<i64>`, `log_path: str`,
    `last_error: str`, `ports_up: u64`, `ports_total: u64`.
- **Managed lifecycle (`mode == "managed"`):**
  - Spawns via `std.sys.spawn_io(cmd, SpawnOptions { stdin: .Null, stdout: .Capture, stderr: .MergeStdout, own_group: true, reset_sigpipe: false, detached: false })`.
  - On each tick: drains available stdout/stderr with `read_stdout_within(mut buf, 5_000_000)` (5 ms) and
    appends to `%APPDATA%\WorkDeck\logs\<id>.log` (rotates current log to `<id>.prev.log` on start,
    matching `ApexCommon.ps1`).
  - Checks `try_wait()`:
    - If `oneshot == true`: exit code `0` -> `Completed`; non-zero -> `Faulted` + tray alert.
    - If `oneshot == false`: unexpected exit while not stopping -> if `auto_restart` is true, check
      circuit breaker (`restarts in last 3600s < 3`): if allowed, record timestamp and restart; else
      mark `Faulted` + tray notification + alarm sound!
  - On Stop (or WorkDeck Quit): calls `child.abort()` (kills full Windows Job Object process tree).
- **Script-pair lifecycle (`mode == "script_pair"`):**
  - Start runs `start_program` + `start_args` detached (so `Start-ApexCompass.ps1` runs its full startup
    and guard); liveness is determined by whether all `health_ports` are listening!
  - Stop runs `stop_program` + `stop_args` so `Stop-ApexCompass.ps1` runs `Save-ApexData` cleanly before
    stopping the database.
- **Detached lifecycle (`mode == "detached"`):**
  - Launches via `ShellExecuteW` (`shell_open`), immediately returns to `Stopped` with status message
    `"Launched <name>."`.

### 3.3 Rotating Local Backups (`backup.blood`)

- Pure exclusion filter `is_backup_excluded(name: str, is_dir: bool) -> bool`.
- Recursive safe file copier `copy_tree_safe(src: str, dst: str) -> u64 needs { std.sys.Fs } fails { std.sys.IoError }`
  (returns copied file count; skips excluded dirs/files and symlinks).
- Timestamped folder naming: `<id>-YYYYMMDD-HHMMSS` (e.g. `apex-emulator-20261230-192000`).
- Atomic commit: copies into `<dest_dir>/<id>-tmp-<epoch>`, verifies `copied_files > 0`, renames to
  `<dest_dir>/<id>-YYYYMMDD-HHMMSS`, then prunes only folders matching `is_backup_folder(id, name)`
  beyond the newest `keep` copies.
- Pure scheduler `BackupSchedule.due(target, last_run_s, now_s) -> bool` checked on tick; failed backup
  triggers a tray notification and sets status warning without crashing.

### 3.4 Tray Notifications & Alarm Sound (`tray.blood` extension)

- Adds `Tray.notify(title, body)` and `play_alert_sound()` (reusing exact proven Win32 `Shell_NotifyIconW`
  balloon + `PlaySoundW`/`MessageBeep` from `Projects/sticky-notes/tray.blood`, with `WORKDECK_MUTE=1`
  override for tests).
- Adds `PlaySoundW`, `MessageBeep` and `winmm` lib to `package.blood`.

### 3.5 Live AI Inbox & CLI Extensions (`cli.blood`, `main.blood`)

New subcommands under `WorkDeck.exe ai ...`:

| Subcommand | Flags | Behavior |
|---|---|---|
| `ports` | `[--out <file>]` | Probes all discovered & service localhost ports; returns `{ ok, ports: [...], conflicts: [...] }` |
| `services` | `[--out <file>]` | Returns configured services with live runtime status (via `inbox/` if GUI is running, else port-probed status) |
| `start` | `--id <svc> [--out <file>]` | Starts service (via `inbox/` when GUI is running; requires running GUI for `managed` services so child handle stays alive) |
| `stop` | `--id <svc> [--out <file>]` | Stops running service (via `inbox/` or `script_pair` stop command) |
| `restart` | `--id <svc> [--out <file>]` | Stops then starts service |
| `logs` | `--id <svc> [--lines <N>] [--out <file>]` | Returns last `N` (default 40) lines of `%APPDATA%\WorkDeck\logs\<id>.log` |
| `backup` | `[--id <target>] [--out <file>]` | Runs backup for one target (or all enabled targets) and returns `{ ok, results: [...] }` |

---

## 4. UI Additions (`view.blood`)

- Adds two sidebar tabs (keeping v1 tabs untouched):
  - **Services (`Ctrl+6`)**: cards for each service with live status pill (`Running` green, `Stopped` grey,
    `Faulted` red, `Completed` blue), live port dots (`5179 ●`), `[Start]` / `[Stop]` / `[Restart]` /
    `[Open URL]` / `[Log]` buttons, and an inline log tail viewer in the right inspector!
  - **Ports & Backups (`Ctrl+7`)**:
    - Top half: **Live Port Map** table showing every configured port, owning project(s), `LISTENING` /
      `FREE` pill, and red `CONFLICT` badge if two projects share a port.
    - Bottom half: **Local Backups** list showing each target, last backup age, backup count kept, and
      `[Backup Now]` button.
- Updates `package.blood` FFI symbols with `PlaySoundW`, `MessageBeep` and `winmm`.

---

## 5. Solo Execution Milestones (v2)

| Milestone | Files | Exit Criteria |
|---|---|---|
| **V2-M1 — Live Port Map** | `port_probe.blood`, `model.blood` (v2 structs) | Unit tests pass for conflict detection + ephemeral localhost TCP probe (`open=true`, `closed=false`) |
| **V2-M2 — Service Config & Supervisor** | `services.blood`, `supervisor.blood` | Unit tests pass for `services.json` round-trip, corrupt recovery, circuit breaker (3 restarts/hr), log rotation, and real `spawn_io` start/read/stop on a dummy child |
| **V2-M3 — Rotating Local Backups** | `backup.blood` | Unit tests pass on temp dirs verifying secret/bloat exclusions (`.env`, `secrets/`, `node_modules/`), atomic rename, and retention pruning (`keep=2`) |
| **V2-M4 — Live AI Inbox & CLI v2** | `cli.blood`, `main.blood` (inbox + CLI) | Unit + live CLI tests pass for `ports`, `services`, `start`, `stop`, `restart`, `logs`, `backup` on isolated synthetic workspace |
| **V2-M5 — UI & Tray Alerts** | `app.blood`, `view.blood`, `tray.blood`, `package.blood` | `blood check`, `blood lint`, `blood test`, and `blood build workdeck.main -o WorkDeck.exe` pass with 0 errors and 0 warnings |
| **V2-M6 — Live Verification & Docs** | `live-tests/v2.ps1`, `.agents/skills/workdeck/SKILL.md`, `README.md`, `docs/PROJECT.md` | All v1 + v2 unit and live tests pass on isolated synthetic workspaces (never touching real services/ports) |
