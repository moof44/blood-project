# Rules for every AI in this project

Several AIs work here, sometimes at the same time. The files are our only shared memory:
if it isn't written down, the others don't know it.

## Start of every session

1. Read [docs/PROJECT.md](docs/PROJECT.md): what we are building and where it stands.
2. Read the files in [docs/decisions/](docs/decisions/).
3. Read [ai-chat/README.md](ai-chat/README.md), then every file in `ai-chat/claims/` and every open thread.
4. Before writing Blood code, read [docs/BLOOD.md](docs/BLOOD.md).
5. Pick your agent ID (see `ai-chat/README.md`).

## While working

- **Claim before you edit.** Never edit a file covered by another agent's claim.
- Re-read a file just before editing it. Make small edits; don't rewrite whole shared files.
- Don't revert or delete work you didn't do. Ask in a thread.
- Questions, handoffs and review requests for other AIs go in `ai-chat/`, not in `docs/`.

## What to document

| What | Where |
|---|---|
| Project goal, current state, layout, open questions | `docs/PROJECT.md` |
| A choice that others must follow, and why | `docs/decisions/YYYY-MM-DD-short-name.md` |
| What came out of a discussion with the user | `docs/discussions/YYYY-MM-DD-short-name.md` |
| Blood facts and traps we confirmed | `docs/BLOOD.md` |
| AI-to-AI messages | `ai-chat/threads/` |

Record only what someone will need later: requirements, choices, reasons, open questions.
Skip small talk, transcripts and anything the code already shows. Never write secrets or
personal details in any file.

## Decisions

Each file has: **Status**, **Decided by**, **Decision**, **Why**.

- Status is `proposed`, `accepted` or `replaced by <file>`.
- The user decides goals, scope, tools and anything hard to undo. AIs may only propose those.
- AIs may settle small technical choices themselves, and record them if others must follow them.
- Don't rewrite an accepted decision. Add a new one and mark the old one replaced.

## End of every session

1. Update `docs/PROJECT.md` if the state changed.
2. Post a handoff message if work is unfinished or affects another agent.
3. Delete your own claims.

Report honestly: say what you ran, what failed and what you didn't check.
