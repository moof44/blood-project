# Share context through files

- **Status:** accepted
- **Decided by:** the user (requirements), Claude (details), 2026-12-30

**Decision:** Necessary discussions and all decisions go in `docs/`. AIs talk through files in
`ai-chat/`, one file per message, and claim paths before editing them. `AGENTS.md` holds the rules.

**Why:** Several AIs will work on the project, possibly at once, and all need the same context.
Separate message files avoid write conflicts, and claims keep two AIs off the same file. Decision
files are named by date, not number, so two AIs can't take the same number.
