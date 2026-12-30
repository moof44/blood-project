# Sticky notes: start with Windows

- **Status:** replaced by [2026-12-30-sticky-notes-ai-and-startup.md](2026-12-30-sticky-notes-ai-and-startup.md)
- **Decided by:** the user (add it, off by default); claude-7c2e (how)

**Decision:** A checkbox in the notes list adds `StickyPad.exe --startup` to the user's own startup list
(registry key `HKCU\...\CurrentVersion\Run`). No admin rights are needed.

- Windows is the only place the setting is stored, so the checkbox always shows what will really happen.
- Started this way, the app shows only notes that were open or are due. With none, it exits, or waits
  without windows if a reminder is set.
- If the user turned the app off in Task Manager or Windows Settings, we say so and don't override it.
- The entry holds the program's full path. If the `.exe` is moved, the box shows as off; tick it again.

**For AIs:** Tests must set `STICKYPAD_RUN_KEY`, as `live-tests/helpers.ps1` does, so they never change
the user's real startup list.
