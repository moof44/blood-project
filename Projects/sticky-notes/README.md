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
| Bullets, headings, undo and redo | Trash with restore; deleting forever takes two clicks |
| Saves by itself | Backup, and recovery from a damaged file |
| | No account; notes stay in one readable file; Markdown export |

**Not included:** bold, italic, underline and strikethrough inside a line, pictures, sync, reminders,
start with Windows.

## Shortcuts

| Keys | Action |
|---|---|
| Ctrl+N / Ctrl+W | New note / close note (it stays in the list) |
| Ctrl+F | All notes and search |
| Ctrl+D | Move to trash |
| Ctrl+P | Keep on top |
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
| `storage.blood` | Loading, saving, backup, export |
| `app.blood` | App state and what each message does |
| `view.blood` | How windows look; keys and clicks |
| `main.blood` | Start-up, single running copy, clipboard, window positions |

All but `main.blood` can be tested without real files or windows, so keep logic out of it.
