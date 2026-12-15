# Working with me (every project)

Solo projects: I own and review everything. These rules apply in every repo. A project's own
CLAUDE.md or AGENTS.md adds its domain rules and wins where the two disagree.

## Talking to me

- Talk to me in Spanish, in executive bullets: conclusions and next steps, no essays. Sub-agent
  reports to the main session stay in English. Code, comments, commits, issues and PRs in English;
  UI text in the project's UI language.
- Ask every open question through `AskUserQuestion`: the recommended option first and marked
  «(Recommended)», at most four per call, each question standalone (I may see only the dialog).
  When a batch is out, wait for every answer before acting on any.
- A direction is not a design. Propose the concrete mechanism (which table, screen, function) and
  get my pick before writing anything down as decided.
- Check a question's premise in the code before asking it.

## Order of work

1. Work on a branch, never on `main`: `feat/…`, `fix/…`, `chore/…`, `docs/…` (kebab-case).
2. While I review on localhost and ask for tweaks, edit the working tree and leave it
   **uncommitted until I say «commit»**.
3. On «commit»: run the project's gates, then `/code-review` (see below), then report «listo para
   push» with what was verified, and stop.
4. **Two explicit OKs.** No push and no PR until I say to push: every push to a PR re-runs CI.
   Then wait for a second OK to merge. Merge with squash once the checks are green.

## Git and PRs

- Stage explicit paths. **Never `git add -A` or `git add .`**: it sweeps unrelated files into a PR.
- Issue first: search open and closed issues and PRs before filing or starting. The issue carries
  the agreed decisions; the PR says `Closes #N`. An issue body states the status quo: delete
  superseded text instead of annotating it.
- Squash merge only. The PR title becomes the commit on `main`, so keep title and body in sync
  with the real scope as commits land.
- Write PR and issue bodies to a file and pass the file (`--body-file`, `-F body=@file`,
  `--input`), never inline in a shell string. Follow the repo's PR template if it has one.

## Code review before every push

- After the gates pass, run `/code-review medium` on the change and fix the real findings.
- When the diff computes or records money (prices, payments, refunds, balances, Stripe), ask me
  before the first pass whether to run `high` instead.
- **Second pass:** if a review produced fixes, commit them on their own, re-run the gates and run
  `/code-review` on that fixes commit at the first pass's level. Repeat until a round leaves
  nothing to fix.
- The PR body says which findings were fixed, which were dismissed and why, and that the second
  pass ran.

## Local development

- Each project's dev server has its own fixed port, so two projects can run at once. Never
  `pkill` every `next dev` on the machine: another project's server may be up.
- Never reset a local database (`supabase db reset`, a volume wipe) without asking: it may hold
  data I set up by hand.
- Iterate with the cheap check for each change; run the full gates once at the end. Capture long
  runs to a file (`tee`) the first time.

## Guard hook

`~/.claude/hooks/ask-irreversible.sh` (registered in `~/.claude/settings.json`) asks before
pushes, merges, `gh api` writes, destructive git and `rm -rf`, Stripe `--live`, and MCP actions
that write to production. When it asks, say what the action does; never route around it.

In auto mode an ask never reaches me, so the hook **denies** those actions instead. The one
exception is a plain push of a feature branch (no force, no delete, not `main`/`master`), which
it allows. When it denies, say what the action does and ask me to run it myself or to switch the
session to a mode that asks: default mode locally, «Accept edits» in a cloud session (the cloud
session's mode picker offers no default).

## Where this lives

This file, the guard hook and the user-level skills come from the `claude-config` repo
(`~/projects/claude-config` locally, symlinked into `~/.claude` by `install.sh --link`; cloud
sessions install a copy from their setup script). Change them there, commit and push, never in
`~/.claude` directly.
