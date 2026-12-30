# The project is a Git repository

- **Status:** replaced by [2026-12-30-git-remote.md](2026-12-30-git-remote.md)
- **Decided by:** the user, 2026-12-30

**Decision:** The whole folder is one Git repository, on branch `main`. It exists only on the user's PC;
there is no remote. Ask the user before adding one or pushing.

**For AIs:**

- Commit only your own files: name them in `git add`, because another AI may be mid-edit in this folder.
- Claims in `ai-chat/claims/` are not committed. They only say who is working now.
- Programs built from the code (`*.exe`) are not committed.
