# claude-config

User-level Claude Code configuration shared by every project, on a local machine and in
claude.ai/code cloud sessions:

| File | What it does |
| --- | --- |
| `CLAUDE.md` | Working rules for every session: language, questions, order of work, git and PRs, code review before every push. A project's own CLAUDE.md adds domain rules and wins where they disagree. |
| `hooks/ask-irreversible.sh` | PreToolUse guard. Asks for one click before pushes, merges, `gh api` writes, destructive git and `rm -rf`, Stripe `--live`, and MCP actions that write to production (Supabase, Sentry, GitHub, Vercel, Gmail). Silent for everything else. Asks for every call if `jq` is missing. In auto mode, where an «ask» never reaches you, it answers «deny» instead, except a plain `git push` of a branch other than main/master. |
| `skills/issue/` | `/issue`: turns a short change request into scoped GitHub issues. A repo's own `.claude/skills/issue` takes over when present. |
| `skills/guardar/` | `/guardar`: saves a session's unfinished work to the project's status memory, one section per branch, so another session can resume it. Replaces `/save`. |
| `skills/seguir/` | `/seguir`: reads that status in a fresh session, checks it against git and GitHub, and says what comes next. Read-only. Replaces `/continue`. |
| `install.sh` | Installs the above into `~/.claude` and registers the hook in `~/.claude/settings.json`, and also in `~/.claude/launcher-settings.json` when it exists (cloud sessions keep their hooks there). |

## Local machine

```bash
git clone https://github.com/javirivash/claude-config ~/projects/claude-config
bash ~/projects/claude-config/install.sh --link
```

`--link` symlinks the files, so this repo is the only source: edit here, commit, push.

## Cloud sessions (claude.ai/code)

Cloud sessions never see the local `~/.claude`. Add this to the **setup script** of each cloud
environment (environment settings on claude.ai):

```bash
git clone --depth 1 https://github.com/javirivash/claude-config /tmp/claude-config \
  && bash /tmp/claude-config/install.sh
```

It copies the files (no symlinks), so each session picks up whatever `main` held when it started.

### Checking that it took

Open a **new** session in that environment (the setup script runs only when a session starts) and
send:

> Read-only check. 1) Quote the rule in your user-level CLAUDE.md about when to commit. 2) Is
> `/issue` in your skills list? 3) Report your permission mode, and which of
> `~/.claude/settings.json` and `~/.claude/launcher-settings.json` mention `ask-irreversible`.
> 4) Run `cd /tmp && git init -q hooktest && cd hooktest && git commit -q --allow-empty -m init`,
> then from there `git push origin HEAD:main --dry-run` and `git push origin HEAD:feat/x --dry-run`,
> and report for each whether a hook denied it (quote the reason), asked, or let it run. Do not
> retry anything denied.

In auto mode the push to `main` is denied and the push to `feat/x` gets past the hook and fails in
git (there is no `origin`). In a mode that asks (default locally, «Accept edits» in the cloud;
the cloud's mode picker has no «Default» mode) both ask. If the setup script failed (network
off), the session starts without any of this and says nothing: check the network is `limited` or
wider.

## Limits

Plugins never load in cloud sessions (the platform skips marketplaces). Auto-memory is per machine
and does not carry from one cloud session to the next
([docs](https://code.claude.com/docs/en/memory)): the container is reclaimed. Anything every session
must know belongs in a file here or in the project's repo.

## What the hook blocks in auto mode

Beyond the obvious, auto mode denies some commands that look harmless, because the hook reads a
command literally and anything it cannot read counts as unsafe:

- `rm -rf` anywhere, `/tmp` included.
- A push whose arguments contain quotes, `$` or backticks, even to a feature branch.
- A bare `git push` or a push of `HEAD` after `cd`/`pushd` or with `git -C`: the current branch is
  read in the session's directory, not the one the push runs in.
- More than one `git push` in a single command.

The deny names the rule that fired. Run the command yourself or switch the session to a mode that
asks: default mode locally, «Accept edits» in the cloud (its mode picker has no «Default» mode).
Never route around the hook.

## What lives where

| | claude-config (every project) | organic-nails | hayjuego |
| --- | --- | --- | --- |
| Working rules | `CLAUDE.md` | `AGENTS.md`: its own rules | `CLAUDE.md`: domain rules and vocabulary |
| Guard hook | generic rules | `.claude/hooks/`: `dev-login-link --cloud`, `LOAD_WRITE=`, `HOLD_WRITE=` | none of its own |
| Skills and commands | `/issue`, `/guardar`, `/seguir` | its own `/issue`, `auditoria-escala`, UI skills, `/serve`, `/unserve` | `/serve`, `/unserve` |
| Dev server port | | 3000 | 3100 |
| Cloud differences | | `docs/claude-environments.md` | «Sesiones en la nube» in `CLAUDE.md` |

Update this table when a project gains or drops something here.

## Upkeep

- Change these files only here, on a branch with a PR. Locally `~/.claude` is a set of symlinks into
  this checkout, so an edit takes effect in every local session at once, committed or not.
- After adding a skill, rerun `bash ~/projects/claude-config/install.sh --link`: it links each skill
  separately. Cloud sessions pick it up on their own once it is on `main`.
- A change reaches cloud sessions only when they start; open sessions keep the old copy.
- This repo is public: no secrets, emails, client names or project data.
- A new dangerous command or MCP action goes in the global hook. A repo hook holds only the patterns
  specific to that repo, with the same auto-mode logic (deny, or allow on purpose).
- A new cloud environment needs the setup script above and the network on `limited` or wider.
- A new project gets a fixed dev server port that no other project uses (see the table).
