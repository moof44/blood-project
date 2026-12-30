# Sticky notes: text styles and reminders

- **Status:** accepted for the features; the design is proposed until the user has tried it
- **Decided by:** the user (add both); claude-7c2e (how)

Adds to [version 1](2026-12-30-sticky-notes-v1.md), which stays in force except where this says otherwise.

**Text styles:** `text` stays plain and a separate `styles` list says which bytes are bold, italic and so on.
Search, tags and older files keep working. Export turns styles into Markdown.

**Reminders:**

- A due note opens by itself, stays on top and shows a red bar until answered. A Windows notification
  is sent too, but never relied on: Windows accepted ours and did not show it on the user's PC. One sent
  through Microsoft's own component did not show either, so a setting such as Do Not Disturb is likely.
- While a reminder waits, closing the last window leaves the app running, with an icon near the clock.
  Quit in the list really quits.
- If the app isn't running at the time, the note rings the next time it starts.
- The tray icon and notification call Windows directly from Blood (`tray.blood`), because `ui.desktop`
  doesn't support them on Windows.
