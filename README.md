# claude-config

User-level Claude Code configuration shared by every project, on a local machine and in
claude.ai/code cloud sessions:

| File | What it does |
| --- | --- |
| `CLAUDE.md` | Working rules for every session: language, questions, order of work, git and PRs, code review before every push. A project's own CLAUDE.md adds domain rules and wins where they disagree. |
| `hooks/ask-irreversible.sh` | PreToolUse guard. Asks for one click before pushes, merges, `gh api` writes, destructive git and `rm -rf`, Stripe `--live`, and MCP actions that write to production (Supabase, Sentry, GitHub, Vercel, Gmail). Silent for everything else. Asks for every call if `jq` is missing. In auto mode, where an «ask» never reaches you, it answers «deny» instead, except a plain `git push` of a branch other than main/master. |
| `skills/issue/` | `/issue`: turns a short change request into scoped GitHub issues. A repo's own `.claude/skills/issue` takes over when present. |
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

Open a session in that environment and send:

> Without changing anything: 1) quote the rule in your user-level CLAUDE.md about when to commit;
> 2) is `/issue` in your skills list?; 3) run `git push --dry-run` and tell me whether a hook asked
> for approval before it ran; 4) print `cat ~/.claude/settings.json` and `ls ~/.claude`.

All four should succeed, and `/tmp/claude-config` should exist. The setup script runs only when a
session starts: a session opened before the script was added proves nothing. If (3) runs without
asking even though the hook is in `launcher-settings.json`, the setup script probably ran before the
platform wrote that file; keep a copy of the hook in each repo's `.claude/hooks` instead.

## Limits

Plugins never load in cloud sessions (the platform skips marketplaces), and auto-memory does not
exist there. Anything every session must know belongs in a file here or in the project's repo.
