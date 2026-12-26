---
name: guardar
description: Checkpoint this session's unfinished work into the project's status memory, so a different session can resume it. Use when the user types /guardar or asks to save the session, wrap up, or switch sessions ("guarda la sesión", "cerramos aquí", "voy a cambiar de sesión"). Not for saving a file or remembering a single fact.
---

Move what lives only in this conversation into memory: unfinished work, the next step, open
questions and lessons. Git, pull requests and issues already hold the rest, so do not repeat it.
Context may be nearly full: work from what you know and avoid re-reading large files.

**Git is read-only here.** No commit, branch, stash, push or checkout.

## 1. Look at what is real

- In one command: date and time, `git status -sb`, current branch, `git log --oneline -5`,
  `git stash list`, `git worktree list`, open PRs, and the issue behind the next step. Where
  `gh pr list` fails (cloud sessions), use `gh api repos/{owner}/{repo}/pulls`.
- Read the project's status memory again now, even if you read it earlier: another session may have
  saved since. Where the conversation and git disagree, git is right.

## 2. Save the lessons

A decision, trap or working rule from this session that git does not hold, and that no memory has
yet, goes in its own memory (or into the one that already covers the topic), never in the status.

## 3. Update the status

Each project has **one** status memory: the `project` memory that tracks its live work, usually named
`project-status` or `<project>-status`. Others may have "status" in their name; go by what they hold.
If there is none, create `project-status`. Every session shares it, with one section per piece of
unfinished work:

```markdown
description: "Next: <the single next step, with its issue number> · saved <YYYY-MM-DD HH:MM>"

Last saved: <YYYY-MM-DD HH:MM TZ>

## Next
<The one thing to do first. Then what waits on the user, one line each.>

## In progress
### <branch>, or <branch>: <topic> when the branch is main
Saved <YYYY-MM-DD HH:MM> · worktree <path> · session ${CLAUDE_SESSION_ID}
- State: <PR, uncommitted files and why each one changed, what was not verified>
- Next: <first concrete action, open question>
- Watch out: <only what would trip the next session>
```

- **The description matters most.** New sessions usually see it without opening the memory, often cut
  short, so the next step comes first. `Next` and the description speak for the whole project: if
  another session's next step is still valid and comes first, keep it and list yours after it.
- **Your section** is the one with this session's id, the one this session resumed, or the one for the
  same branch and topic whose work this session carried on. Replace it whole, keeping what is still
  unfinished in it; if there is none, add one. Leave other sessions' sections as they are.
- **Take finished sections out.** Asking for this checkpoint is the user's request to remove from the
  status your replaced section, and any section that is finished now, whatever it said when it was
  saved: its PR is merged, its worktree is clean or gone, its branch has no stash and no commit newer
  than the PR's head (`headRefOid`; after a squash, git lists merged commits as unmerged), and no
  question in it is still open. Save its lessons first (step 2). Remove nothing else, and never a
  whole memory.
- **Nothing unfinished?** If the work is merged, the tree is clean and the next step has an issue,
  leave no section of yours: update `Next`, the description and the date, and stop. Always keep the
  `## In progress` heading, with `None.` under it when it is empty: `/seguir` tells the format by it.
- **Backlog stays in the issue tracker.** Cite issue numbers. Work you found and did not do: suggest
  filing it, and note it under `Next` until it has an issue.
- No history of what shipped, no credentials, no customers' personal data.

**Old format.** A status without `## In progress` predates this skill. Put the new sections on top and
leave the old text below, under `## Older notes`. Turn into sections whatever is still unfinished in
pending handoffs: files in `handoffs/` (not `handoffs/archive/`), or memories named `handoff-*` or
`handoffs-*`, except `handoffs-archive-*` and those marked archived. Then tell the user which
handoffs and older notes can go, and remove them only if they say so.

## Where memory lives

Follow this session's own memory instructions for format and permissions. It is one of these:

- **Memory tools** (`memory_list`, `memory_str_replace`…): kept in the user's account, flat, no
  folders and no index to maintain. Each edit passes the version you just read; if it is refused
  because the memory changed, read it again and redo your edit on top.
- **A memory folder** (`…/memory/`): plain files. Make targeted edits, re-read if one fails, and keep
  the one-line pointer in `MEMORY.md` in step with the description.
- **Neither, or a folder in a cloud session** (its machine is discarded, files included): print the
  section in full and say that it exists only in this chat.

## 4. Report

In the user's language, a few bullets: what was saved, the next step, what waits on them, and
anything that could not be saved. If context is about to run out, step 3 comes before everything.
