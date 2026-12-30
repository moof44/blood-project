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
| Bold, italic, underline, strikethrough | Reminders: plays an alarm sound, opens the note on top with a red bar until answered |
| Bullets, headings, undo and redo | Trash with restore; deleting forever takes two clicks |
| Saves by itself | One-click copying of logins, with passwords shown as dots |
| | Hourly backups, and recovery from a damaged file |
| | Optional start with Windows (opens your notes right away at sign-in) |
| | AI command interface (`StickyPad.exe ai ...`) with live inbox & password masking |
| | No account; notes stay in one readable file; Markdown export |

**Not included:** pictures, sync, repeating reminders.

## Logins

A line such as `Username: ana`, `2nd password: x` or `TIN: 123` gets a copy button at its right edge. It
copies only the part after the label. Passwords show as dots; click the eye to show one, and again to
hide it. Closing the note hides it too.

- Labels work in any capitals. Words like `password`, `pass`, `pw` and `PIN` count as passwords, and so do
  common misspellings. The label needs `:` or `=` after it (for passwords, ` - ` works too). A password
  on the line below its label is **not** hidden.
- Passwords are also dots in the notes list, window titles, reminders and what screen readers get.
- Search and tags ignore password values. Export leaves them out.
- Selecting text and pressing Ctrl+C or Ctrl+X takes the real password, and the note says so.
- Dots only stop people reading the screen. `notes.json` and the backups hold passwords as plain text,
  and Windows keeps copied text in its clipboard history if that is turned on.

## Reminders

Click the bell. Times it understands: `16:30`, `4pm`, `20 min`, `2 hours`, `tomorrow 9:00`, `fri 9:00`,
`2027-01-05 7:30`. A day without a time means 9:00.

Reminders need the app running. While one is waiting, the app stays on after you close its windows, with
a yellow icon near the clock; click it or start the app again to see your notes. After Quit, a missed
reminder shows the next time the app starts.

To keep reminders working and see your notes right away after a PC restart, tick **Start with Windows**
at the bottom of the notes list (or run `StickyPad.exe ai startup on`). If you move `StickyPad.exe`,
enable it again.

## AI access & Google Calendar sync

AI assistants can safely read, search, add, edit, trash, and set reminders via `StickyPad.exe ai <cmd>`
(`list`, `get`, `add`, `edit`, `trash`, `restore`, `startup`). When StickyPad is already running, the
command sends a request through `<data dir>\inbox\` so the live windows update immediately without
risking `notes.json` corruption. Password values are always masked in AI responses.

See the workspace skill at `.agents/skills/stickypad/SKILL.md`, which also mirrors StickyPad reminders
to Google Calendar when the Google Calendar plugin is connected.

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

Backups are in the same folder:

- `notes.backup.json` is a copy made each time the app starts.
- `notes.backup-<date>-<time>.json` is made hourly while the app runs, if a note changed. The last 8
  working ones are kept. The app deletes only files with exactly this kind of name.

If `notes.json` is damaged or missing, the app loads the newest backup that works and says which. A
damaged file is renamed, never overwritten, and damaged or empty notes never replace a backup.

To go back to a backup yourself: click Quit, rename `notes.json`, then copy the backup to `notes.json`.

## Code

| File | Contents |
|---|---|
| `model.blood` | Notes, search, tags, trash |
| `editor.blood` | Text editing and line wrapping |
| `secrets.blood` | Finding labelled values and hiding passwords |
| `when.blood` | Reading and writing reminder times |
| `storage.blood` | Loading, saving, backup, export |
| `app.blood` | App state and what each message does |
| `view.blood` | How windows look; keys and clicks |
| `tray.blood` | Icon near the clock and Windows notifications |
| `startup.blood` | The "Start with Windows" option |
| `cli.blood` | AI CLI argument parsing, password-masked JSON views, and command execution |
| `main.blood` | Start-up, single running copy, live AI inbox, clipboard, window positions, reminders |

All but `main.blood`, `tray.blood` and `startup.blood` can be tested without real files or windows, so keep logic out of it.
