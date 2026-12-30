# Sticky notes: copy and hide, and hourly backups

- **Status:** accepted for the features; the choices below are proposed until the user has tried them
- **Decided by:** the user (add both); claude-9f4b (how)

**Copy and hide:** `secrets.blood` finds `Label: value` in the plain text each time it is drawn. Nothing about
it is saved and the note's text never changes. Which passwords are showing is forgotten when the note closes.

| Where | Passwords | Why |
|---|---|---|
| List, titles, reminders, screen readers | Always 8 dots, so the length is hidden | Seen without asking |
| Note | One dot per character, until shown | The caret and clicks need real positions |
| Search and tags | Ignored | A result would give the password away |
| Ctrl+C, Ctrl+X | Real text, with a message | Copying dots would lose the password when moving text |
| Markdown export | Left out | One click would put every login in a file meant for sharing |

When unsure, hide: PINs, short forms and misspellings count as passwords. **New places that show note text must
use `title_of`, `preview_of` or `masked`, never `note.text`.**

**Backups:** the start-up copy stays. Hourly copies are added, only if notes changed (moving a window doesn't
count), and the newest 8 that load are kept. Recovery takes the most recently written backup that loads, of
either kind. Notes with no text are never backed up. Only names matching `is_hourly` are ever deleted.

**For AIs:** tests set `STICKYPAD_BACKUP_S` (seconds) to avoid waiting an hour.
