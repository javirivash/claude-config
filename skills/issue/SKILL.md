---
name: issue
description: Turn a short change request into fully scoped GitHub issues in the current repo. Takes a chat message from a client, a screenshot of that chat, or meeting notes with several one-line changes; splits them, checks each against the backlog (open and closed issues and PRs), researches the code, builds the scope with the owner through AskUserQuestion, and files or updates the issues. Use for "/issue", "documenta esto como issue", "el cliente pidió…", "de la reunión salieron estos cambios".
---

# /issue: from a one-line request to a scoped issue

**First, look for a project version.** If the repo has `.claude/skills/issue/SKILL.md`, read it and
follow it instead of this file: it knows the project's vocabulary, data and planning files. This
file is the generic fallback.

The input is short and informal. The output is one GitHub issue per real change, written so a later
session can build it without asking again: status quo, goal, the agreed decisions, and whatever is
still open.

Talk to the owner in Spanish, in executive bullets. Write issues in English. Change nothing but
GitHub issues: no code, no branch, no database writes.

## 0. Find the repo

`gh repo view --json nameWithOwner -q .nameWithOwner` (or parse `git remote get-url origin`). Call it
`<repo>` below. Read the project's CLAUDE.md / AGENTS.md for its domain vocabulary and for any
roadmap or scope document it points to (`docs/roadmap.md`, `docs/alcance.md`, …).

Prefer `gh api` (REST) over `gh issue …` / `gh pr …`: a cloud session refuses GraphQL. Write every
body to a file in the scratchpad and pass it with `-F body=@<file>` or `--input <file>`.

## 1. Read the input and split it

- **Text:** take it as given. **Screenshot:** read the image and transcribe the request; quote the
  client's words exactly in your notes, since the wording often carries the real need.
- Split it into **one statement per change**, numbered. One message often mixes a bug, a wish and a
  question. Rephrase each in one Spanish line in the project's vocabulary, and note the code terms
  you will search for (table, route, component names).
- A statement that is only a question («¿se puede…?») is answered in the report, not filed, unless
  answering it turns up a change.

## 2. Triage each statement against what already exists

Search before anything else, issues and PRs separately (GitHub answers 422 to a search without
`is:issue` or `is:pull-request`):

```
for t in issue pull-request; do
  gh api -X GET search/issues -f q='repo:<repo> is:'"$t"' <words>' -f per_page=20 \
    --jq '.items[] | "\(.number)\t\(.state)\t\(if .pull_request then "PR" else "issue" end)\t\(.title)"'
done
```

- Run **at least three searches** per statement: the UI words in Spanish, the code words in
  English, and the screen or table name.
- Search allows about 30 calls a minute. On a 403 or 429 wait a minute and retry; never read an
  error as zero hits.
- Read the body of every plausible hit (`gh api repos/<repo>/issues/<n> --jq .body`), closed ones
  too: closed may mean shipped (find its PR) or declined on purpose («not planned»).
- Check the project's roadmap or scope document: a request may contradict a decision already taken.

Classify each statement:

| Class | Meaning | What you do |
| --- | --- | --- |
| **Nuevo** | nothing covers it | steps 3–5 |
| **Ya existe #N** | an open issue asks for the same thing | add what is new to #N, no new issue |
| **Parte de #N** | a larger open issue already includes it | add it to #N's scope |
| **Ya hecho** | shipped (closed by PR #M) | say where it lives; if the client could not find it, that is a finding (copy, navigation) |
| **Descartado antes** | closed as not planned, or against a decision | quote the reason; ask whether something changed |

**Stop and show the triage** as a short table (statement → class → #N) before reading code.
Research on a duplicate is wasted. Ask judgment calls with AskUserQuestion, recommended first.

## 3. Research each statement you will file or extend

Propose a **concrete mechanism**, not a direction: «a "Debe $X" chip on the row, from the
`balance` view», not «show what they owe».

- **Code:** find the screen, loader and action involved, and read the UI path before claiming the
  app cannot do something. Note file paths for the issue.
- **Schema first:** read the generated database types before writing SQL; guessed columns fail.
- **Production data, read-only, only if the project allows it:** count real cases with SELECTs to
  size the change. Never write. Put counts in the issue, never personal data (emails, phones, ids).
- Flag the rules that bite if the change touches them: money, permissions, messages to customers.

## 4. Build the scope with the owner

- AskUserQuestion for every open point: at most four per call, recommended option first, each
  question standalone. Wait for every answer of a batch before acting.
- Ask what changes the build: which screens, who sees it, the edge cases, whether it messages
  anyone, what it replaces. Put the proposed mechanism in the option text.
- Check each question's premise in the code first: an edge case the UI cannot reach wastes a
  question.
- If the project has a roadmap with phases or a scope document, ask where the change belongs.
- Repeat until nothing open would change what gets built. What the owner leaves open goes into
  «To decide», and the issue cannot be built until it is settled.

## 5. File or update, directly

Create the issue as soon as the scope is settled; no extra confirmation.

Title: one English sentence of the change in the user's terms. Body:

```
## Problem
<status quo with file paths; the real case with its date and counts>

## Goal
<one paragraph: what is true when this is done>

## Decisions
<only what the owner chose in step 4, or what follows with no alternative; one mechanism each>

## To decide
<only if something was explicitly left open; omit otherwise>

## Out of scope
<what was discussed and left out, with the issue it belongs to if any>

## Notes for the build
<your own suggestions the owner did not decide. Omit if none. Not agreed>
```

Keep «Decisions» to the owner's. Your own ideas go under «Notes for the build»: a later session
reads «Decisions» as agreed and builds it without asking.

Labels from the existing set only (`gh api repos/<repo>/labels --jq '.[].name'`). Create with
`gh api repos/<repo>/issues --input <file.json>` (`{"title", "body", "labels": [...]}`).

**Existing issue:** rewrite its body to the new status quo, deleting superseded text:
`gh api -X PATCH repos/<repo>/issues/<n> -F body=@<file>`. Ask before reopening a closed issue.

Copy every issue number and URL from the API response; never write one from memory.

## 6. Report

Executive bullets in Spanish, one line per statement: what was asked → **created / updated /
already done / declined / answered** with its link, and anything left in «To decide». Then the
related issues that touch the same rule or screen (and whether to build them together), and which
new issue is ready to build.
