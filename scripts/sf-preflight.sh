#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage: sf-preflight.sh <g0|g5> --repo PATH --remote URL --branch NAME
  --workspace persistent|temporary [--purpose test|persistent]
  --upstream REF [--worktree-policy report|clean]
  [--allow-temporary] [--subject factory|project] [--factory-root PATH]
  [--deliverable PATH ...]
EOF
  exit 2
}

die() {
  printf 'FAIL: %s\n' "$1" >&2
  exit 1
}

resolve_existing_path() {
  local path="$1"
  local parent name

  if [ -d "$path" ]; then
    (cd -- "$path" && pwd -P)
    return
  fi

  parent="$(dirname -- "$path")"
  name="$(basename -- "$path")"
  (cd -- "$parent" && printf '%s/%s\n' "$(pwd -P)" "$name")
}

[ "$#" -ge 1 ] || usage
gate="$1"
shift
case "$gate" in
  g0|g5) ;;
  *) usage ;;
esac

repo=''
expected_remote=''
expected_branch=''
expected_upstream=''
workspace=''
purpose='persistent'
worktree_policy='report'
allow_temporary=0
subject='project'
factory_root=''
deliverables=()

while [ "$#" -gt 0 ]; do
  case "$1" in
    --repo|--remote|--branch|--upstream|--workspace|--purpose|--worktree-policy|--subject|--factory-root|--deliverable)
      [ "$#" -ge 2 ] || usage
      case "$1" in
        --repo) repo="$2" ;;
        --remote) expected_remote="$2" ;;
        --branch) expected_branch="$2" ;;
        --upstream) expected_upstream="$2" ;;
        --workspace) workspace="$2" ;;
        --purpose) purpose="$2" ;;
        --worktree-policy) worktree_policy="$2" ;;
        --subject) subject="$2" ;;
        --factory-root) factory_root="$2" ;;
        --deliverable) deliverables+=("$2") ;;
      esac
      shift 2
      ;;
    --allow-temporary)
      allow_temporary=1
      shift
      ;;
    *) usage ;;
  esac
done

[ -n "$repo" ] || usage
[ -n "$expected_remote" ] || usage
[ -n "$expected_branch" ] || usage
[ -n "$expected_upstream" ] || usage
[ -n "$workspace" ] || usage
case "$workspace" in persistent|temporary) ;; *) usage ;; esac
case "$purpose" in test|persistent) ;; *) usage ;; esac
case "$worktree_policy" in report|clean) ;; *) usage ;; esac
case "$subject" in factory|project) ;; *) usage ;; esac

if [ "$subject" = factory ]; then
  [ -n "$factory_root" ] || usage
fi

if [ "$workspace" = temporary ] && [ "$purpose" != test ] && [ "$allow_temporary" -ne 1 ]; then
  die 'temporary workspace is allowed only for tests or explicit authorization'
fi

actual_root="$(git -C "$repo" rev-parse --show-toplevel 2>/dev/null)" || die 'not a Git repository'
actual_root="$(resolve_existing_path "$actual_root")" || die 'Git root cannot be resolved'
expected_root="$(resolve_existing_path "$repo")" || die 'configured repository path cannot be resolved'
[ "$actual_root" = "$expected_root" ] || die "unexpected Git root: expected $expected_root, got $actual_root"
if [ "$subject" = factory ]; then
  expected_factory_root="$(resolve_existing_path "$factory_root")" || die 'Factory root cannot be resolved'
  [ "$actual_root" = "$expected_factory_root" ] || die 'factory preflight cannot validate project target'
fi

actual_remote="$(git -C "$actual_root" remote get-url origin 2>/dev/null)" || die 'origin remote is unavailable'
[ "$actual_remote" = "$expected_remote" ] || die "unexpected repository identity: expected $expected_remote, got $actual_remote"

actual_branch="$(git -C "$actual_root" symbolic-ref --quiet --short HEAD 2>/dev/null)" || die 'HEAD is detached'
[ "$actual_branch" = "$expected_branch" ] || die "unexpected branch: expected $expected_branch, got $actual_branch"

actual_upstream="$(git -C "$actual_root" rev-parse --abbrev-ref --symbolic-full-name '@{upstream}' 2>/dev/null || true)"
if [ "$actual_upstream" != "$expected_upstream" ]; then
  die "unexpected upstream: expected $expected_upstream, got ${actual_upstream:-<none>}"
fi

worktree_status="$(git -C "$actual_root" status --porcelain=v1)"
if [ "$worktree_policy" = clean ] && [ -n "$worktree_status" ]; then
  die 'worktree is not clean'
fi

printf 'subject=%s\nroot=%s\nremote=%s\nbranch=%s\nupstream=%s\nworktree=%s\nworkspace=%s\n' \
  "$subject" \
  "$actual_root" "$actual_remote" "$actual_branch" "${actual_upstream:-<none>}" \
  "${worktree_status:+dirty}" "$workspace"

if [ "$gate" = g5 ]; then
  [ "${#deliverables[@]}" -gt 0 ] || die 'no permanent deliverables configured'
  for deliverable in "${deliverables[@]}"; do
    if [[ "$deliverable" = /* ]]; then
      destination="$deliverable"
    else
      destination="$actual_root/$deliverable"
    fi
    [ -e "$destination" ] || die "missing permanent deliverable: $destination"
    resolved_destination="$(resolve_existing_path "$destination")" || die "deliverable destination cannot be resolved: $destination"
    printf 'deliverable=%s\n' "$resolved_destination"
  done
fi

printf 'PASS: %s\n' "$gate"
