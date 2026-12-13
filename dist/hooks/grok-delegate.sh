#!/usr/bin/env bash
# grok-delegate <explore|worker|review> <message file> [<session UUID>]
# grok-delegate pair <worker brief> <review brief>
# Runs grok on a brief (new session) or on a follow-up message (resume). Constants live in the env (GROK_SANDBOX, ...).
# pair runs a worker and its reviewer in turns until the review passes, at most 3 review rounds. In the folder of the
# review brief the worker writes its message of round n to to-review-<n>.md and the reviewer its report to review-<n>.md
# (the verdict word on its first line); this script writes the reviewer's answer for the worker to to-worker-<n>.md.
# Exit: 2 usage error, 3 brief rejected by the gate, 4 grok stopped for a permission, else grok's own exit code.
# Output of a run: "session <UUID>" when grok starts, then GROK OK | GROK FAILED (exit N) | GROK STOPPED (permission
# required), then grok's output. pair prints a line before each run and "PAIR ENDED: ..." last.
set -u
die() { echo "grok-delegate: $1" >&2; exit 2; }
reject() { echo "BRIEF REJECTED — standing rules missing"; exit 3; }
out=$(mktemp "${TMPDIR:-/tmp}/grok-delegate.XXXXXX") || die "cannot create a temp file"
trap 'rm -f "$out"' EXIT

gate() {  # gate <role> <brief>: the gate matches whole lines, with U+2014 em dashes
  [ -f "$2" ] && [ -r "$2" ] || die "cannot read $2"
  case "$(head -n 1 "$2")" in "# Brief — $1:"*) ;; *) reject ;; esac
  grep -Fxq "## Standing rules — $1" "$2" || reject
  grep -Fxq "(end of standing rules — $1)" "$2" || reject
}

folder() {  # folder <message file>: sets $cwd from its "Working directory:" line, else the current directory
  cwd=$(grep -m 1 -E '^Working directory: /' "$1")
  cwd=${cwd#Working directory: }
  [ -d "${cwd:=$PWD}" ] || die "working directory $cwd is not a directory"
}

run() {  # run <role> <message file> [<session UUID>]: prints the run; sets $uuid and $code, leaves grok's output in $out
  local role=$1 file=$2 sess flags last stopped=
  case "$role" in explore|worker|review) ;; *) die "role must be explore, worker or review, not $role" ;; esac
  [ -f "$file" ] && [ -r "$file" ] || die "cannot read $file"
  case "$file" in /*) ;; *) file=$PWD/$file ;; esac  # grok runs with another --cwd
  if [ "$#" -eq 3 ]; then  # resume: a follow-up message, no gate check; the session keeps the folder of its first run
    uuid=$3
    case "$uuid" in ""|*[!0-9a-f-]*) die "unknown session $uuid" ;; esac
    sess=(-r "$uuid") cwd=$PWD
  else
    gate "$role" "$file"; folder "$file"
    if [ -r /proc/sys/kernel/random/uuid ]; then uuid=$(cat /proc/sys/kernel/random/uuid); else uuid=$(uuidgen); fi
    uuid=$(printf %s "$uuid" | tr '[:upper:]' '[:lower:]')
    [ -n "$uuid" ] || die "cannot make a session UUID"
    sess=(-s "$uuid")
  fi
  if [ "$role" = worker ]; then  # no web, no subagents, no MCP, and none of the tools a delegate's task does not need
    flags=(--yolo --disallowed-tools "web_search,web_fetch,task,search_tool,use_tool,workflow,image_gen,image_edit,image_to_video,reference_to_video,enter_plan_mode,exit_plan_mode,ask_user_question" --deny 'MCPTool(*)' --deny 'Bash(git *)')
  else
    flags=(--yolo --tools "read_file,grep,list_dir,write,run_terminal_cmd" --disallowed-tools "search_replace,web_search,web_fetch,task,search_tool,use_tool" --deny 'MCPTool(*)' --deny 'Bash(git *)' --deny 'Bash(rm *)' --deny 'Bash(mv *)')
  fi
  echo "session $uuid"  # first, so that a run stopped from outside can still be resumed
  grok --prompt-file "$file" --model grok-4.7 --effort xhigh --max-turns 100 \
    --cwd "$cwd" "${sess[@]}" "${flags[@]}" > "$out" 2>&1 < /dev/null
  code=$?
  last=$(grep -v '^[[:space:]]*$' "$out" | tail -n 1)  # grok prints this note only when it runs without --yolo
  case "$last" in *"was not run, as a headless run cannot ask for approval"*) stopped=1 ;; esac
  if [ "$code" -eq 0 ] && [ -n "$stopped" ]; then
    code=4; echo "GROK STOPPED (permission required)"
  elif [ "$code" -eq 0 ]; then echo "GROK OK"
  else echo "GROK FAILED (exit $code)"; fi
  cat "$out"
}

if [ "${1:-}" = pair ]; then
  [ "$#" -eq 3 ] || die "usage: grok-delegate pair <worker brief> <review brief>"
  wb=$2 rb=$3
  gate worker "$wb"; gate review "$rb"; folder "$wb"; folder "$rb"  # both briefs, before anything runs
  dir=$(cd "$(dirname "$rb")" && pwd) || die "cannot find the folder of $rb"
  for f in "$dir"/to-review-[0-9]*.md "$dir"/review-[0-9]*.md "$dir"/to-worker-[0-9]*.md; do
    [ ! -e "$f" ] || die "$dir already holds a round: a pair needs a folder of its own"
  done
  n=1 rounds=0 verdict=none r=none
  echo "--- worker, round 1"; run worker "$wb"; w=$uuid
  while [ "$code" -eq 0 ] && [ -s "$dir/to-review-$n.md" ]; do  # no message for the reviewer: the worker has stopped
    echo "--- review, round $n"
    if [ "$n" -eq 1 ]; then run review "$rb"; r=$uuid; else run review "$dir/to-review-$n.md" "$r"; fi
    [ "$code" -eq 0 ] && [ -s "$dir/review-$n.md" ] || break
    rounds=$n verdict=$(head -n 1 "$dir/review-$n.md" | grep -o -E 'PASS-WITH-NOTES|PASS|FAIL|ESCALATE' | head -n 1)
    verdict=${verdict:-none}  # no verdict word on the first line counts as not passed
    { echo "Message from your reviewer, round $n:"; echo; cat "$out"; } > "$dir/to-worker-$n.md"
    echo "--- worker, after review $n"; run worker "$dir/to-worker-$n.md" "$w"
    case "$verdict" in PASS*|ESCALATE*) break ;; esac
    [ "$n" -lt 3 ] || break  # the review of the second fix round was the last
    n=$((n+1))
  done
  echo "PAIR ENDED: review rounds $rounds, last verdict $verdict, worker session $w, reviewer session $r"
  exit "$code"
fi

[ "$#" -eq 2 ] || [ "$#" -eq 3 ] || die "usage: grok-delegate <explore|worker|review> <message file> [<session UUID>] | grok-delegate pair <worker brief> <review brief>"
run "$@"
exit "$code"
