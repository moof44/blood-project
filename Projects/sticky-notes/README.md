# StickyPad

Our own version of Windows Sticky Notes, written in Blood. "StickyPad" is a working name.

## Run and check

    blood build sticky_notes.main -o StickyPad.exe
    blood test
    blood check
    blood lint

`live-tests/` drives the real `.exe` through its own windows. Each script's header shows how to run it.

## What it does

| Same as Microsoft's | Added |
|---|---|
| Separate note windows that reopen where they were | Keep any note on top of other windows |
| List of all notes with search | Checklists with clickable boxes and a count |
| Seven colours, one dark | `#tags`: click one to filter |
| Bold, italic, underline, strikethrough | Reminders: the note opens by itself and stays on top until answered |
| Bullets, headings, undo and redo | Trash with restore; deleting forever takes two clicks |
| Saves by itself | Backup, and recovery from a damaged file |
| | Optional start with Windows, off by default |
| | No account; notes stay in one readable file; Markdown export |

**Not included:** pictures, sync, repeating reminders.

## Reminders

Click the bell. Times it understands: `16:30`, `4pm`, `20 min`, `2 hours`, `tomorrow 9:00`, `fri 9:00`,
`2027-01-05 7:30`. A day without a time means 9:00.

Reminders need the app running. While one is waiting, the app stays on after you close its windows, with
a yellow icon near the clock; click it or start the app again to see your notes. After Quit, a missed
reminder shows the next time the app starts.

To keep reminders working after a PC restart, tick **Start with Windows** at the bottom of the notes
list. If you move `StickyPad.exe`, tick it again.

## Shortcuts

| Keys | Action |
|---|---|
| Ctrl+N / Ctrl+W | New note / close note (it stays in the list) |
| Ctrl+F | All notes and search |
| Ctrl+D | Move to trash |
| Ctrl+P | Keep on top |
| Ctrl+B / Ctrl+I / Ctrl+U / Ctrl+Shift+X | Bold / italic / underline / strikethrough |
| Ctrl+T / Ctrl+Shift+L / Ctrl+H | Checklist / bullets / heading |
| Ctrl+Enter | Tick the current item |
| Ctrl+Z / Ctrl+Y | Undo / redo |

Typing `- `, `[ ] ` or `# ` at the start of a line works too.

## Where notes are kept

`%APPDATA%\StickyPad\notes.json`. Set `STICKYPAD_DIR` to use another folder; always do this when testing.
`notes.backup.json` is a copy made each time the app starts, so recovering from it loses what was
written since then. A damaged file is renamed, never overwritten.

## Code

| File | Contents |
|---|---|
| `model.blood` | Notes, search, tags, trash |
| `editor.blood` | Text editing and line wrapping |
| `when.blood` | Reading and writing reminder times |
| `storage.blood` | Loading, saving, backup, export |
| `app.blood` | App state and what each message does |
| `view.blood` | How windows look; keys and clicks |
| `tray.blood` | Icon near the clock and Windows notifications |
| `startup.blood` | The "Start with Windows" option |
| `main.blood` | Start-up, single running copy, clipboard, window positions, reminders |

All but `main.blood`, `tray.blood` and `startup.blood` can be tested without real files or windows, so keep logic out of it.
