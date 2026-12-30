# GitHub remote repository

- **Status:** accepted
- **Decided by:** the user, 2026-12-30

Replaces [2026-12-30-git-repository.md](2026-12-30-git-repository.md).

**Decision:** The whole `blood` folder is one Git repository on branch `main`, with `origin` set to
<https://github.com/moof44/blood-project>.

**Why:** The user provided this GitHub repository for the whole project.

**For AIs:**

- Commit only your own files: name them in `git add`, because another AI may be mid-edit in this folder.
- Claims in `ai-chat/claims/` are not committed. They only say who is working now.
- Programs built from the code (`*.exe`) are not committed.
- Never commit secrets, credentials, OAuth tokens, or real user notes.
