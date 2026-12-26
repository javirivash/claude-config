---
name: seguir
description: Resume a project in a fresh session. Reads the status memory that /guardar keeps, checks it against git and GitHub, and says what to do next. Use when the user types /seguir, or opens a session asking where things stand ("¿dónde nos quedamos?", "ponme al día", "where were we"). Not for "sigue" or "continúa" in the middle of a task.
---

Orient a cold session in seconds. Memory is a snapshot from the last `/guardar`: check it before you
repeat it. **Read-only:** no memory changes, and nothing in git beyond `git fetch`.

1. **Read** the project's status memory (the `project` memory that tracks its live work, usually
   `project-status` or `<project>-status`) and the memories that its next step links to. List
   memories anew first, because the list from session start may be old. If the status has no
   `## In progress` heading it is in the old format: also read pending handoffs (files in `handoffs/`
   outside `archive/`, or memories named `handoff-*` or `handoffs-*`, except `handoffs-archive-*` and
   those marked archived). If there is no status, say so and brief from git and GitHub alone.
2. **Check** it in one command: `git fetch`, `git status -sb`, `git log --oneline -8`,
   `git stash list`, `git worktree list`, recent PRs in any state, open issues. Then confirm each
   claim you will repeat: is the PR still open, the issue still open, the uncommitted work still in
   its worktree? Where memory disagrees with git or GitHub, memory is wrong.
   Uncommitted changes that no section mentions may belong to a session that is open right now: report
   them and touch nothing there until the user says whose they are.
3. **Choose** the section to resume: the one for the current branch, or the only one. With several
   candidates, list them and ask which. If its worktree is another folder, say so before any work.
4. **Brief** the user in their language, in a few bullets: where things stand and how old the save is;
   what changed since (only if something did); the next step, by issue number; what waits on them.
   Then stop and wait for their go-ahead.

If a detail is missing, the section's session id finds the original conversation:
`~/.claude/projects/*/<session id>.jsonl` on the machine that saved it. Search it, don't read it whole.
