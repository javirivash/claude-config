#!/bin/bash
# PreToolUse guard: answer "ask" (one-click approval) for irreversible or production actions,
# so the session can run in bypassPermissions without prompting for anything else.
# Silent (exit 0, no output) for everything else: the normal permission flow continues.
#
# Bash: git push · gh pr merge · gh api writes (explicit -X/--method POST|PUT|PATCH|DELETE, or
#       --input/-f/-F/--field/--raw-field without an explicit GET, which gh sends as POST) ·
#       supabase db reset|push · rm -rf · git reset --hard · git clean -f · git branch -D ·
#       stripe CLI with --live · writes to sentry.io (any non-GET method, or a body)
# MCP:  on any server, matched by the action name: the Supabase tools that write or cost, the
#       Sentry tools that write, the GitHub tools that push, merge or open a PR, the Vercel tools
#       that deploy, promote, roll back or change env vars, domains, DNS or the firewall, and the
#       Gmail tools that send or trash.
#
# Auto mode: there an "ask" never reaches the owner and the call just runs (seen in a claude.ai/code
# cloud session, 2026-11-28). So when the session's permission_mode is "auto" (or "dontAsk") the
# guard answers "deny" instead, which is enforced, with a reason telling the session to hand the
# action to the owner. One exception: a plain `git push` of a branch other than main/master, with
# no force or delete, is allowed in auto mode, because that is how a cloud session delivers work.
#
# User-level hook: install.sh puts it in ~/.claude/hooks and registers it in ~/.claude/settings.json
# for every project, local and cloud. Generic rules only: a project adds its own patterns in a repo
# hook (.claude/hooks). Where both run, a call may ask twice.

input=$(cat)

# Fail closed: without jq the guard cannot read the call, so it asks for every one it is shown.
if ! command -v jq >/dev/null 2>&1; then
  printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"Guardia sin jq: no puede leer la llamada"}}'
  exit 0
fi
tool=$(printf '%s' "$input" | jq -r '.tool_name // ""')
mode=$(printf '%s' "$input" | jq -r '.permission_mode // ""')
cwd=$(printf '%s' "$input" | jq -r '.cwd // ""')

auto_mode() { [ "$mode" = auto ] || [ "$mode" = dontAsk ]; }

ask() {
  if auto_mode; then
    # The picker's label, not the API value, so the user can find it in the menu.
    case "$mode" in auto) label="«Auto»" ;; *) label="«Don't ask»" ;; esac
    jq -n --arg r "$1: bloqueado en modo $label, donde no se le puede pedir aprobación al usuario. Pídele que lo haga él o que cambie la sesión a un modo que pida aprobación: «Default» en local, «Accept edits» en la nube (su selector no ofrece «Default»)." \
      '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason: $r}}'
  else
    jq -n --arg r "$1" '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask", permissionDecisionReason: $r}}'
  fi
  exit 0
}

# True when a `git push` command only pushes a branch other than main/master, without force,
# delete or mirror. Used only in auto mode; anything it cannot read counts as unsafe. On false,
# push_why says which rule fired, for the deny message.
push_why=""
unsafe() { push_why=$1; set +f; return 1; }
safe_branch_push() {
  local seg rest tok remote_seen=0 skip=0 refspecs=() dst current
  seg=$(printf '%s' "$1" | grep -Eo "git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+)*[[:space:]]+push([[:space:]][^;&|]*)?" | head -1)
  [ -n "$seg" ] || { unsafe "no pude leer el comando"; return 1; }
  # Only one push per command, so the check below covers everything it pushes.
  [ "$(printf '%s' "$1" | grep -Eo "${B}git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+)*[[:space:]]+push([[:space:]]|$)" | wc -l | tr -d ' ')" = 1 ] \
    || { unsafe "más de un push en el comando"; return 1; }
  rest=${seg#*push}
  # The words are read literally: quotes would shift remote and refspec, and a variable or a
  # command substitution could expand to main. Either one makes the push unreadable.
  case "$rest" in
    *[\'\"]*) unsafe "argumentos entre comillas, no los puedo leer"; return 1 ;;
    *[\$\`]*) unsafe "variable o sustitución de comando, no la puedo leer"; return 1 ;;
  esac
  set -f # split $rest into words without expanding globs
  for tok in $rest; do
    # The value of an option given as a separate word (`-o ci.skip`) is neither remote nor refspec.
    if [ $skip = 1 ]; then skip=0; continue; fi
    case "$tok" in
      --force|--force-with-lease*|--force-if-includes|+*) unsafe "push forzado: $tok"; return 1 ;;
      --delete) unsafe "borra una rama remota: $tok"; return 1 ;;
      --mirror|--all|--prune) unsafe "afecta varias ramas a la vez: $tok"; return 1 ;;
      --push-option|--repo|--receive-pack|--exec) skip=1 ;;
      --*) ;;
      # Short options may be clustered (`-uf`); `o` takes the rest of the word or the next one.
      -*)
        case "${tok%%o*}" in
          *f*) unsafe "push forzado: $tok"; return 1 ;;
          *d*) unsafe "borra una rama remota: $tok"; return 1 ;;
        esac
        case "$tok" in *o) [ "${tok%%o*}o" = "$tok" ] && skip=1 ;; esac
        ;;
      *)
        if [ $remote_seen = 0 ]; then remote_seen=1; else refspecs+=("$tok"); fi
        ;;
    esac
  done
  set +f
  # The current branch is read in the session's cwd; after a `cd` or with `git -C` the push runs
  # in another repo, so a destination that depends on it cannot be checked.
  local elsewhere=0
  if printf '%s' "$1" | grep -Eq "${B}(cd|pushd)([[:space:]]|$)" || printf '%s' "$seg" | grep -Eq "git[[:space:]]+([^[:space:]]+[[:space:]]+)*-C[[:space:]]"; then
    elsewhere=1
  fi
  if [ ${#refspecs[@]} -eq 0 ]; then
    [ $elsewhere = 0 ] || { unsafe "push de la rama actual en otro directorio"; return 1; }
    current=$(git -C "${cwd:-.}" rev-parse --abbrev-ref HEAD 2>/dev/null) || { unsafe "no pude leer la rama actual"; return 1; }
    refspecs=("$current")
  fi
  for tok in "${refspecs[@]}"; do
    case "$tok" in :*) unsafe "borra una rama remota: $tok"; return 1 ;; esac # ":branch" deletes it
    dst=${tok##*:}
    [ -n "$dst" ] || { unsafe "destino vacío: $tok"; return 1; }
    dst=${dst#refs/heads/}
    case "$dst" in
      main|master|HEAD)
        if [ "$dst" = HEAD ]; then
          [ $elsewhere = 0 ] || { unsafe "push de HEAD en otro directorio"; return 1; }
          dst=$(git -C "${cwd:-.}" rev-parse --abbrev-ref HEAD 2>/dev/null)
        fi
        case "$dst" in
          main|master) unsafe "push a $dst"; return 1 ;;
          "") unsafe "no pude leer la rama actual"; return 1 ;;
        esac ;;
    esac
  done
  return 0
}

# MCP tools are matched by the action after the last "__", not by server prefix: the local stdio
# server is `mcp__supabase__*`, but the claude.ai Supabase connector (the only one in cloud
# sessions) carries another prefix. A same-named action on another server (Vercel's
# create_project) asks too, which is the safe side.
case "$tool" in
  Bash) ;;
  mcp__*)
    case "${tool##*__}" in
      apply_migration|execute_sql|deploy_edge_function|run_notebook|delete_notebook|\
      create_branch|delete_branch|merge_branch|reset_branch|rebase_branch|\
      create_project|pause_project|restore_project|confirm_cost|\
      update_issue|add_issue_note|link_issue|unlink_issue|update_project|\
      create_alert_rule|update_alert_rule|delete_alert_rule|\
      create_monitor|create_metric_monitor|create_uptime_monitor|\
      update_metric_monitor|update_uptime_monitor|delete_metric_monitor|delete_uptime_monitor|\
      delete_monitor_environment|create_dsn|update_dsn|create_team|\
      add_team_to_project|remove_team_from_project|\
      merge_pull_request|push_files|create_or_update_file|delete_file|create_pull_request|\
      create_deployment|cancel_deployment|request_promote|request_rollback|assign_alias|\
      start_rolling_release|approve_rolling_release_stage|complete_rolling_release|\
      create_project_env|edit_project_env|add_project_domain|verify_project_domain|\
      buy_domain|create_or_transfer_domain|create_record|update_record|replace_domain_dns_records|\
      put_firewall_config|update_firewall_config|update_attack_challenge_mode|unpause_project|\
      send_message|reply|forward|trash_message|trash_thread)
        ask "Producción (MCP): ${tool##*__}"
        ;;
    esac
    exit 0
    ;;
  *) exit 0 ;;
esac

cmd=$(printf '%s' "$input" | jq -r '.tool_input.command // ""')
# A command boundary: start, or after ; & | ( newline, `, $( — so "legit push" in a string is unlikely to match.
B='(^|[;&|(`[:space:]])'

if printf '%s' "$cmd" | grep -Eq "${B}git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+)*[[:space:]]+push([[:space:]]|$)"; then
  if auto_mode && safe_branch_push "$cmd"; then
    : # auto mode: a plain push of a feature branch is how a cloud session delivers work
  else
    ask "git push${push_why:+ ($push_why)}"
  fi
fi
if printf '%s' "$cmd" | grep -Eq "${B}gh[[:space:]]+pr[[:space:]]+merge([[:space:]]|$)"; then
  ask "gh pr merge"
fi
if printf '%s' "$cmd" | grep -Eq "${B}gh[[:space:]]+api([[:space:]]|$)"; then
  api=$(printf '%s' "$cmd" | grep -Eo "gh[[:space:]]+api[^;&|]*")
  method=$(printf '%s' "$api" | grep -Eio -- "(-X[[:space:]]*|--method[=[:space:]]+)['\"]?(GET|POST|PUT|PATCH|DELETE)" | grep -Eio "GET|POST|PUT|PATCH|DELETE" | tail -1 | tr '[:lower:]' '[:upper:]')
  if [ -n "$method" ] && [ "$method" != "GET" ]; then
    ask "gh api $method"
  fi
  if [ -z "$method" ] && printf '%s' "$api" | grep -Eq -- "[[:space:]](--input|-f|-F|--field|--raw-field)([=[:space:]]|$)"; then
    ask "gh api POST (lleva cuerpo: --input/-f/-F)"
  fi
fi
if printf '%s' "$cmd" | grep -Eq "${B}supabase[[:space:]]+([^;&|]*[[:space:]])?db[[:space:]]+(reset|push)([[:space:]]|$)"; then
  ask "supabase db $(printf '%s' "$cmd" | grep -Eo 'db[[:space:]]+(reset|push)' | head -1 | awk '{print $2}')"
fi
if printf '%s' "$cmd" | grep -Eq "${B}rm[[:space:]]+([^;&|]*[[:space:]])?(-[a-zA-Z]*[rR][a-zA-Z]*f[a-zA-Z]*|-[a-zA-Z]*f[a-zA-Z]*[rR][a-zA-Z]*)([[:space:]]|$)" \
   || printf '%s' "$cmd" | grep -Eq "${B}rm[[:space:]]+[^;&|]*(-[rR]|--recursive)[[:space:]][^;&|]*(-f|--force)([[:space:]]|$)" \
   || printf '%s' "$cmd" | grep -Eq "${B}rm[[:space:]]+[^;&|]*(-f|--force)[[:space:]][^;&|]*(-[rR]|--recursive)([[:space:]]|$)"; then
  ask "rm -rf"
fi
if printf '%s' "$cmd" | grep -Eq "${B}git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+)*[[:space:]]+reset[[:space:]]+([^;&|]*[[:space:]])?--hard([[:space:]]|$)"; then
  ask "git reset --hard"
fi
if printf '%s' "$cmd" | grep -Eq "${B}git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+)*[[:space:]]+clean[[:space:]]+([^;&|]*[[:space:]])?(-[a-zA-Z]*f[a-zA-Z]*|--force)([[:space:]]|$)"; then
  ask "git clean -f"
fi
if printf '%s' "$cmd" | grep -Eq "${B}git([[:space:]]+-[cC][[:space:]]+[^[:space:]]+)*[[:space:]]+branch[[:space:]]+([^;&|]*[[:space:]])?(-D|--delete[[:space:]]+(--force|-f)|(--force|-f)[[:space:]]+(--delete|-d))([[:space:]]|$)"; then
  ask "git branch -D"
fi
if printf '%s' "$cmd" | grep -Eq "${B}stripe[[:space:]][^;&|]*--live([[:space:]=]|$)"; then
  ask "stripe --live (modo real)"
fi
if printf '%s' "$cmd" | grep -Eq "sentry\.io"; then
  if printf '%s' "$cmd" | grep -Eio -- "(-X[[:space:]]*|--request[=[:space:]]+)['\"]?(POST|PUT|PATCH|DELETE)" >/dev/null \
     || printf '%s' "$cmd" | grep -Eq -- "[[:space:]](-d|--data[a-z-]*|--json|-F|--form)([=[:space:]]|$)"; then
    ask "Sentry: escritura (resolver/ignorar/borrar un issue)"
  fi
fi
exit 0
