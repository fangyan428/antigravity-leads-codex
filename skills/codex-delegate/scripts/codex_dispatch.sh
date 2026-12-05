#!/usr/bin/env bash
# Lightweight dispatcher for local OpenAI Codex CLI (start / resume).
set -euo pipefail

usage() {
  cat <<'HELP'
Usage:
  codex_dispatch.sh start RUN_DIR [--cd DIR] [--mode consult|review|spec|goal]
      [--propose] [--tier sol|astra] [--model MODEL] [--effort LEVEL]
      [--sandbox read-only|workspace-write] [--add-dir DIR]... [--search] [--fast]
  codex_dispatch.sh resume RUN_DIR [PROMPT_FILE] [--execute spec|goal]
      [--tier sol|astra] [--model MODEL] [--effort LEVEL]
      [--sandbox read-only|workspace-write] [--search] [--fast]

Defaults:
  spec / review  -> sol   (CODEX_SOL_MODEL,   default gpt-6.2-sol,   effort high)
  consult / goal -> astra (CODEX_ASTRA_MODEL, default gpt-6.2-astra, effort high)
  consult / review / --propose run read-only until resumed with --execute spec|goal.
  Omit PROMPT_FILE only when using --execute to approve a --propose plan as written.
HELP
}

die() { echo "ERROR: $*" >&2; exit 2; }
abs_dir() { [[ -d $1 ]] && (cd -P -- "$1" && pwd); }
[[ ${1:-} != -h && ${1:-} != --help ]] || { usage; exit 0; }
[[ $# -ge 2 ]] || { usage >&2; exit 2; }

cmd=$1
run_dir=$(abs_dir "$2") || die "run dir not found: $2"
shift 2

script_path=${BASH_SOURCE[0]}
while [[ -L $script_path ]]; do
  link_dir=$(cd -P -- "$(dirname -- "$script_path")" && pwd)
  script_path=$(readlink -- "$script_path")
  [[ $script_path == /* ]] || script_path=$link_dir/$script_path
done
script_dir=$(cd -P -- "$(dirname -- "$script_path")" && pwd)
contract_dir=$script_dir/../resources/contract
codex_bin=${CODEX_BIN:-codex}
command -v jq >/dev/null || die "jq is required"
command -v "$codex_bin" >/dev/null || die "codex not found: $codex_bin"

meta=$run_dir/meta.json
workdir=$PWD mode=goal phase=execute sandbox='' model='' effort='' session='' skip_git=false
add_dirs=()

case $cmd in
  start)
    [[ ! -e $meta ]] || die "run already started; use resume"
    input=$run_dir/task.md ;;
  resume)
    [[ -f $meta ]] || die "missing $meta; start a session first"
    input=''
    if [[ $# -ge 1 && $1 != --* ]]; then
      input=$1; shift
    fi
    workdir=$(jq -r .workdir "$meta")
    mode=$(jq -r .mode "$meta")
    phase=$(jq -r .phase "$meta")
    prev_phase=$phase
    sandbox=$(jq -r .sandbox "$meta")
    model=$(jq -r .model "$meta")
    effort=$(jq -r .effort "$meta")
    session=$(jq -r .session_id "$meta")
    skip_git=$(jq -r .skip_git "$meta")
    while IFS= read -r d; do
      [[ -n $d ]] && add_dirs+=("$d")
    done < <(jq -r '.add_dirs[]?' "$meta") ;;
  *) die "expected start or resume" ;;
esac

propose=false search=false fast=false execute='' tier='' new_model='' new_effort='' new_sandbox=''
while (($#)); do
  case $1 in
    --propose) [[ $cmd == start ]] || die "--propose is start-only"; propose=true; shift; continue ;;
    --search)  search=true; shift; continue ;;
    --fast)    fast=true; shift; continue ;;
    --mode|--cd|--add-dir) [[ $cmd == start ]] || die "$1 is start-only" ;;
    --execute) [[ $cmd == resume ]] || die "--execute is resume-only" ;;
    --tier|--model|--effort|--sandbox) ;;
    *) die "unknown option: $1" ;;
  esac
  [[ -n ${2:-} && $2 != --* ]] || die "$1 requires a value"
  case $1 in
    --mode) mode=$2 ;; --cd) workdir=$2 ;;
    --add-dir) d=$(abs_dir "$2") || die "add-dir not found: $2"; add_dirs+=("$d") ;;
    --execute) execute=$2 ;; --tier) tier=$2 ;; --model) new_model=$2 ;;
    --effort) new_effort=$2 ;; --sandbox) new_sandbox=$2 ;;
  esac
  shift 2
done

case $mode in consult|review|spec|goal) ;; *) die "invalid mode: $mode" ;; esac
if [[ $cmd == start ]]; then
  case $mode in consult|review) phase=$mode ;; esac
  if $propose; then
    [[ $phase == execute ]] || die "--propose requires spec or goal"
    phase=propose
  fi
  if [[ $phase == execute ]]; then
    sandbox=${new_sandbox:-workspace-write}
  else
    [[ -z $new_sandbox || $new_sandbox == read-only ]] || die "read-only phase ($phase) cannot use --sandbox $new_sandbox"
    sandbox=read-only
  fi
  if [[ -z $tier && -z $new_model ]]; then
    case $mode in spec|review) tier=sol ;; *) tier=astra ;; esac
  fi
elif [[ -n $execute ]]; then
  [[ $execute == spec || $execute == goal ]] || die "--execute requires spec or goal"
  mode=$execute; phase=execute; sandbox=${new_sandbox:-workspace-write}
elif [[ -n $new_sandbox ]]; then
  [[ $phase == execute || $new_sandbox == read-only ]] || die "read-only phase ($phase) requires --execute spec|goal to enable writing"
  sandbox=$new_sandbox
fi

if [[ -n $input ]]; then
  [[ -r $input ]] || die "cannot read prompt: $input"
else
  [[ -n $execute ]] || die "resume requires PROMPT_FILE"
  [[ $prev_phase == propose ]] || die "PROMPT_FILE can only be omitted when approving a --propose session"
fi

case $tier in
  sol)   model=${CODEX_SOL_MODEL:-gpt-6.2-sol};     effort=high ;;
  astra) model=${CODEX_ASTRA_MODEL:-gpt-6.2-astra}; effort=high ;;
  '')    [[ $cmd == start && ( $new_model == *sol* || $new_model == *astra* ) ]] && effort=high || true ;;
  *)     die "invalid tier: $tier" ;;
esac
model=${new_model:-$model}
effort=${new_effort:-$effort}
workdir=$(abs_dir "$workdir") || die "workdir not found: $workdir"
git -C "$workdir" rev-parse --is-inside-work-tree >/dev/null 2>&1 || skip_git=true

n=1
while [[ -e $run_dir/round-$n ]]; do ((++n)); done
rd=$run_dir/round-$n
mkdir -p -- "$rd"

{
  if [[ $cmd == start ]]; then
    cat "$contract_dir/common.md"
    printf '\n'
    if $propose; then
      cat "$contract_dir/propose.md"
      case $mode in
        spec) printf '\nMode constraint: The overall design and boundaries are set by the spec. Verify implementation details, blast radius, and potential conflicts against the spec; if the spec itself conflicts with the goal or existing contracts, call it out directly.\n' ;;
        goal) printf '\nMode constraint: Only the goal and hard constraints are given. Investigate and propose the concrete change scope, implementation approach, and verification criteria; if the premise is invalid or major ambiguity exists, call it out directly.\n' ;;
      esac
    else
      cat "$contract_dir/$mode.md"
    fi
    printf '\n---\n\n'
  elif [[ -n $execute ]]; then
    printf '# Execution Phase\n\nThe lead agent approved execution. Round-1 collaboration rules remain in effect (especially: no git commit/push/reset or history rewrites, do not touch unrelated edits, no weakening tests/assertions or hardcoding, keep KISS/YAGNI, and match the task language). The execution contract below supersedes the previous read-only rules and reply format.\n\n'
    cat "$contract_dir/$mode.md"
    printf '\n---\n\n'
  fi
  if [[ -n $input ]]; then
    cat -- "$input"
  else
    printf 'Approved as proposed. Proceed with executing the plan from the previous round.\n'
  fi
} > "$rd/prompt.md"

args=(exec -C "$workdir" -s "$sandbox")
if ((${#add_dirs[@]} > 0)); then
  for d in "${add_dirs[@]}"; do args+=(--add-dir "$d"); done
fi
[[ $cmd == resume ]] && args+=(resume "$session")
args+=(-m "$model")
[[ -n $effort ]] && args+=(-c "model_reasoning_effort=\"$effort\"")
$search   && args+=(-c 'web_search="live"')
$fast     && args+=(-c 'service_tier="priority"')
$skip_git && args+=(--skip-git-repo-check)
args+=(--json -o "$rd/result.md" -)

t0=$SECONDS rc=0
"$codex_bin" "${args[@]}" < "$rd/prompt.md" > "$rd/events.jsonl" 2> "$rd/stderr.log" || rc=$?
dur=$((SECONDS - t0))

id=$(jq -r 'select(.type=="thread.started") | .thread_id' "$rd/events.jsonl" 2>/dev/null | head -n1 || true)
[[ -n $id ]] || id=$session

warn=''
if ((rc == 0)); then
  if [[ ! -s $rd/result.md ]]; then
    rc=1
    warn='codex exited 0 with empty result.md'
  elif [[ -n $id ]]; then
    jq_args=(
      -n --arg workdir "$workdir" --arg mode "$mode" --arg phase "$phase"
      --arg sandbox "$sandbox" --arg model "$model" --arg effort "$effort"
      --arg session_id "$id" --argjson skip_git "$skip_git"
      '$ARGS.named + {add_dirs:$ARGS.positional}' --args
    )
    if ((${#add_dirs[@]} > 0)); then jq_args+=("${add_dirs[@]}"); fi
    jq "${jq_args[@]}" > "$meta"
  else
    warn='missing session_id in events.jsonl; meta.json not written (session cannot be resumed)'
  fi
fi

{
  printf 'round:      %s (%s)\nmode:       %s (%s / %s)\nmodel:      %s (%s)\n' \
    "$n" "$cmd" "$mode" "$phase" "$sandbox" "$model" "${effort:-default}"
  printf 'exit_code:  %s (%ss)\nsession_id: %s\nresult:     %s/result.md\n' \
    "$rc" "$dur" "${id:-none}" "$rd"
  [[ -n $warn ]] && printf 'warning:    %s\n' "$warn"
  if ((rc != 0)); then printf 'stderr:     %s/stderr.log\n' "$rd"; fi
} | tee "$rd/summary.txt"

if ((rc != 0)) && [[ -s $rd/stderr.log ]]; then
  printf '\n===== stderr (last 20 lines) =====\n'
  tail -n 20 -- "$rd/stderr.log"
fi

if [[ $phase != consult && -s $rd/result.md ]]; then
  printf '\n===== Codex output =====\n'
  head -n 150 -- "$rd/result.md"
  if (( $(wc -l < "$rd/result.md") > 150 )); then echo "... (truncated, see $rd/result.md)"; fi
fi
exit "$rc"
