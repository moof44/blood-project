# Sticky notes: show on Windows startup, AI access, and Google Calendar sync

- **Status:** accepted
- **Decided by:** the user (goals and choices), antigravity-4b9d (technical design), 2026-12-30

Replaces the sign-in visibility rule in [2026-12-30-sticky-notes-start-with-windows.md](2026-12-30-sticky-notes-start-with-windows.md);
the registry key, `STICKYPAD_RUN_KEY` test rule, and Task Manager blocked-state handling remain in force.

**Decisions:**

1. **Show notes right away on Windows startup:** When launched with `--startup`, StickyPad reopens any
   notes that were left open, and if none were left open it opens the notes list right away instead of
   staying hidden or exiting.
2. **AI CLI and live inbox (`StickyPad.exe ai ...`):** AI tools interact with StickyPad through a CLI
   subcommand (`list`, `get`, `add`, `edit`, `trash`, `restore`, `startup`) that outputs JSON.
   - When StickyPad is already running, the CLI drops a request file in `<STICKYPAD_DIR>/inbox/` and
     waits for the running app to apply it to live state and write a response file, so `notes.json` is
     never corrupted by concurrent writes.
   - When StickyPad is not running, the CLI acquires `app.lock`, applies the same command directly,
     and saves `notes.json`.
   - Password fields (per `secrets.blood`) are always masked in `list` and `get` responses so AI tools
     never read or leak real passwords.
   - AI tools may soft-delete (`trash`) and `restore`, never permanently purge.
3. **Google Calendar sync (Option A — AI-driven):** Rather than embedding OAuth/TLS inside StickyPad
   (Blood TLS is unaudited), the `stickypad` AI skill instructs the AI to mirror StickyPad reminders to
   Google Calendar using the official Google Calendar plugin when connected.
