# Blood notes

Source: <https://github.com/anomalyco/blood> · Site: <https://blood-lang.org> · MIT license.
Written from the official docs for **v0.0.27** (released 2026-12-30), except where "Confirmed by us" says otherwise.

## Read before coding

Blood is new, so **don't write it from memory or guess from Rust**. Use the docs for our version:

- [Guide for coding agents](https://github.com/anomalyco/blood/blob/v0.0.27/skills/blood/SKILL.md): syntax, `std` signatures, commands. Read this first.
- [Language guide](https://github.com/anomalyco/blood/tree/v0.0.27/docs/guide), including `traps.md`
- [Examples](https://github.com/anomalyco/blood/tree/v0.0.27/examples)
- [Windows guide](https://github.com/anomalyco/blood/blob/v0.0.27/docs/windows-bootstrap.md)

Once installed, `blood guide <topic>` works offline.

## What it is

A general-purpose language that compiles to native code and WebAssembly. Ownership is checked at
compile time, with no garbage collector. Functions declare the services they use
(`needs { std.sys.Fs }`) and the errors they raise (`fails { E }`); tests swap services with `provide`.

## Limits that affect us

- **Early pre-alpha.** No backward compatibility before 1.0, and there were 9 releases from 22 to 30
  December 2026. All AIs must use the same version; upgrading is a decision for the user.
- **Windows is experimental.** The desktop UI and full test suites passed there on an earlier
  compiler and have not been re-run since.
- **Not for production security.** Crypto and TLS are unaudited, and the ownership checker still
  accepts some unsafe programs.
- `std.Map` has a predictable hash. Use `std.SecureMap` for untrusted keys.

## Daily commands

| Do | Command |
|---|---|
| New project | `blood new <name>` |
| While editing | `blood test` |
| Before calling work done | `blood check`, `blood lint`, `blood test` |
| Run / build | `blood run` / `blood build` |
| Look for an existing library first | `blood pkg search <word>`, `blood map --sig 'std.*<word>*'` |

## Easy mistakes

- `let i: u64 = 0` can be reassigned; there is no `let mut`.
- `needs` and `fails` go after the return type.
- Write `.Some(x)`, `.None`, `.Ok(x)`, `.Err(e)`.
- Closures are `{ x => ... }`, not `|x| ...`.
- Convert with `x.to_u64()`, not `as`. Build strings with `"$name ${expr}"`, not `+`.
- No trailing `;`, and comments are `//` only.

## Confirmed by us

Add facts here only after running them, with the Blood version.

**v0.0.27 on Windows 11, 2026-12-30:**

- `blood new`, `test`, `check`, `lint`, `run` and `build` work on the starter project. The `.exe` was 110 KB.
- A small desktop app with the `ui` package builds (1.3 MB `.exe`), opens a real window, handles
  clicks and closes cleanly. Windows UI Automation can read its text and press its buttons, so
  apps can be tested that way.
- Add `ui` with `blood pkg add ui --allow-ffi --allow-callback blood_ui_live_relayout_cb`.
- `ui` apps can be tested without a window using `ui.Scene` and `ui.FakeShell`.
- Apps with several windows need the `ui.app` package (`ui.app.Runner`). See `Projects/sticky-notes`.
- The built-in multi-line text editor gets no keyboard input through `ui.app` on Windows (read in the
  source, not tested), so sticky notes has its own.
- Space arrives as `Key { .Space }`; other printable characters arrive as `Text`. Ctrl is `mods.cmd`.
- Without `ld_flags: ["-Wl,/SUBSYSTEM:WINDOWS"]` in `package.blood`, a console window opens too.
- `x[a..b]` on text borrows from `x`. Add `.clone()` before changing or storing it.
- A closure that uses outside variables can't be kept in a `let`; pass it straight to the call.
- In simulated key releases (`WM_KEYUP`), set the released flags, or every letter is typed twice.
- `ui.desktop` has no notifications or tray icon on Windows. `Projects/sticky-notes/tray.blood` does both
  without C code: it makes a hidden window and gives Windows a `@c_fn` function to call.
- `ui` has no italic setting. Load an italic font file into slot 16 or above with `Runner.font`.
- A `button_box` style without `bg` is drawn white, even on a dark window.
- `v.text` and `v.text_box` don't paint their style's `bg`. Put the text in a `row` that has it.
- A child with `on_click` inside an `on_input` area gets the click; the area doesn't.
- `std.sys.Fs.stat(path).modified` works for sorting files by age.
- `std.os.args()` omits `argv[0]` (the program name): `args[0]` is the first command-line argument.
- `std.sys.Stdio.write_out` writes to redirected stdout even in a `/SUBSYSTEM:WINDOWS` executable,
  so a desktop app can also serve JSON CLI subcommands.
- To keep running with no windows, use `Runner.set_quit_policy(.Explicit)`; `sh.every` timers still fire.
- `std.sys.Process.run_status(cmd)` works on Windows 11 with `std.sys.command`, `std.sys.in_dir`,
  `std.sys.arg`, and `std.sys.timeout`, capturing UTF-8 stdout cleanly. When stdio is captured (default),
  Blood starts children with `CREATE_NO_WINDOW`, so console tools like `git` do not flash a window.
- `std.sys.Fs.list(dir)` returns `Vec<std.sys.DirEntry>` with `name`, `kind` (`File`/`Dir`/`Symlink`/`Other`),
  and `hidden`.
- `ShellExecuteW` links cleanly via `libs: ["shell32"]` in `package.blood` for opening folders, files,
  URLs, or terminals from a `/SUBSYSTEM:WINDOWS` app.
- `std.sys.Net.connect(SocketAddr.V4 { ip: Ipv4Addr { addr: 0x7f00_0001 }, port }, .Some(Timespec { sec: 0, nsec: 50_000_000 }))`
  probes localhost TCP ports natively on Windows 11 in milliseconds (tested against an ephemeral
  `std.sys.Net.listen` socket). `std.os.Fd` is linear—consume it with `defer std.sys.Net.close_quiet(move fd)`.
- `std.sys.spawn_io(cmd, SpawnOptions.piped())` works on Windows 11: starts a child in a Windows Job
  Object (so `abort()` terminates the full process tree), supports non-blocking `read_stdout_within`
  and `try_wait()`, and exposes `pid()`.
- Not tried yet: the rest of `ui.desktop`.
