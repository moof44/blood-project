# Sticky notes, version 1

- **Status:** accepted for the goal; the feature choices are proposed until the user has tried them
- **Decided by:** the user (build our own sticky notes and upgrade them); claude-7c2e (which features)

**Decision:** Build the app in `Projects/sticky-notes`. Features and omissions are in its
[README](../../Projects/sticky-notes/README.md).

**Choices others must follow:**

- Notes are plain text with Markdown-like line starts (`# `, `- `, `[ ] `, `[x] `). This keeps files
  readable, but bold or pictures inside a line would need a new format.
- `notes.json` has a `version`. New fields need a default so older files still load.
- Never save over a file that failed to load.
- Only one copy runs per data folder, so two copies can't overwrite each other.

**Why these upgrades:** They answer common complaints about Microsoft's app; see
[the discussion](../discussions/2026-12-30-sticky-notes.md).
