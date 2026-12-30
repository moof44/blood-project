---
name: stickypad
description: Create, search, read, edit, trash, and set reminders on the user's StickyPad desktop notes, and mirror reminders to Google Calendar. Use whenever the user asks to note something down, save a sticky note, check/search/update their notes, or set/manage a reminder.
---

# StickyPad Notes & Reminders

StickyPad is the user's local Blood desktop sticky notes app. Its executable is at:
`f:\Programming\blood\Projects\sticky-notes\StickyPad.exe`

Always interact with StickyPad through its `ai` CLI subcommand — **never** edit `%APPDATA%\StickyPad\notes.json` directly, because StickyPad locks and holds notes in memory while running. The `ai` CLI automatically talks to the running StickyPad window via its live inbox (or safely acquires `app.lock` when StickyPad is closed) and returns JSON.

## Commands

Run in PowerShell (capture stdout with `$out = & ...` so Windows passes the pipe to the GUI executable):

```powershell
$exe = 'f:\Programming\blood\Projects\sticky-notes\StickyPad.exe'

# List / search notes (passwords are automatically masked)
& $exe ai list
& $exe ai list --query "groceries #home"
& $exe ai list --trash

# Read one note's full (masked) text
& $exe ai get --id 3

# Add a new note (opens immediately by default; use --closed to keep it closed until reminder)
& $exe ai add --text "Call dentist #personal" --remind "tomorrow 9:00" --color blue --on-top

# Add a multiline note via a temporary UTF-8 file
& $exe ai add --text-file "C:\path\to\note.txt" --remind "2027-01-05 14:30"

# Edit an existing note (replace text, append lines, set or clear reminder, change color/on-top)
& $exe ai edit --id 3 --append "[ ] Bring insurance card"
& $exe ai edit --id 3 --remind "fri 10:00"
& $exe ai edit --id 3 --clear-remind

# Soft-delete to trash or restore (AI never permanently purges)
& $exe ai trash --id 3
& $exe ai restore --id 3

# Check or toggle "Start with Windows"
& $exe ai startup status
& $exe ai startup on
```

### Supported `--remind` formats
`16:30`, `4pm`, `in 20 min`, `in 2 hours`, `tomorrow 9:00`, `fri 10:00`, `2027-01-05 14:30`. A day without a time defaults to `09:00`.

### Colors
`yellow` (0), `green` (1), `pink` (2), `purple` (3), `blue` (4), `grey` (5), `charcoal` (6).

## Reminder Pop-up Behavior
When a StickyPad reminder alarms, StickyPad automatically opens that note window on top of other windows with its full content and a red reminder bar until dismissed (and sends a Windows notification). If StickyPad is not currently running when you add a reminder, you may launch `& $exe --startup` (detached) so the reminder stays armed in the background.

## Google Calendar Sync (Option A)

Whenever the user asks to **set, change, or clear a reminder** in StickyPad:

1. **Update StickyPad first** using `ai add` or `ai edit` and read the returned JSON (`note.id`, `note.title`, `note.remind_at`, `note.text`).
2. **Mirror to Google Calendar** using the Google Calendar plugin (`gcalendar`), if installed and signed in:
   - **New reminder:** Create a Google Calendar event at `note.remind_at` (default 15–30 min duration unless specified) with title `note.title` and description containing the masked note body plus `[StickyPad #<id>]`.
   - **Updated reminder:** Find the matching `[StickyPad #<id>]` event and update its time/details.
   - **Cleared reminder / trashed note:** Remove the matching `[StickyPad #<id>]` event (or ask if unsure).
   - If the Google Calendar plugin is not installed or signed in yet, still complete the StickyPad reminder and tell the user to connect the Google Calendar plugin to enable calendar sync.

## Security & Testing Rules
- **Passwords:** StickyPad stores real client logins. Its `ai list` and `ai get` commands automatically mask password values with dots (`••••••••`). Never write passwords into Google Calendar events, commit them to Git, or echo them in chat.
- **Testing:** When running automated tests or experiments, always set `$env:STICKYPAD_DIR` to an isolated temporary folder so you never touch `%APPDATA%\StickyPad\notes.json`.
