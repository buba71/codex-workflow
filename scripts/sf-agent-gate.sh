#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage: sf-agent-gate.sh verify-gate --manifest FILE --repo ROOT --gate G0|G1|G2|G3|G4 [--scope-path PATH ...]
       sf-agent-gate.sh g5 --repo PATH --remote URL --branch NAME --upstream REF
  --workspace persistent|temporary --manifest PATH --scope-path PATH
  [--deliverable PATH ...] [--operations-root PATH]
       sf-agent-gate.sh status-baseline --repo PATH --operations-root PATH
EOF
  exit 2
}

blocked() {
  printf 'BLOCKED: %s\n' "$1" >&2
  exit 1
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

if [ "${1:-}" = status-baseline ]; then
  shift
  repo=''; operations_root=''
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --repo|--operations-root)
        [ "$#" -ge 2 ] || usage
        if [ "$1" = --repo ]; then repo="$2"; else operations_root="$2"; fi
        shift 2 ;;
      *) usage ;;
    esac
  done
  [ -n "$repo" ] && [ -n "$operations_root" ] || usage
  repo_root="$(git -C "$repo" rev-parse --show-toplevel 2>/dev/null)" || blocked 'not a Git repository'
  repo_root="$(cd -- "$repo_root" && pwd -P)"
  case "$operations_root" in /*|*/../*|../*|*"/..") blocked 'operations root must be repository-relative' ;; esac
  operations_absolute="$(realpath -m -- "$repo_root/$operations_root")"
  case "$operations_absolute" in "$repo_root"/*) ;; *) blocked 'operations root must remain within repository root' ;; esac
  operations_relative="${operations_absolute#"$repo_root"/}"
  if [ -e "$repo_root/$operations_root" ] || [ -L "$repo_root/$operations_root" ]; then
    [ "$(cd -- "$repo_root/$operations_root" 2>/dev/null && pwd -P)" = "$operations_absolute" ] || blocked 'operations root must not escape through a symlink'
  fi
  git -C "$repo_root" ls-files -- "$operations_relative" | grep -q . && blocked 'operations root contains tracked files'
  git -C "$repo_root" check-ignore -q -- "$operations_relative/.sf-ignore-probe" || blocked 'operations root is not ignored by Git'
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    case "$path" in "$operations_relative"|"$operations_relative"/*) continue ;; esac
    index_hash="$(git -C "$repo_root" rev-parse ":$path" 2>/dev/null || printf absent)"
    worktree_hash="$(git -C "$repo_root" hash-object --no-filters -- "$path" 2>/dev/null || printf absent)"
    printf 'tracked|%s|index=%s|worktree=%s\n' "$path" "$index_hash" "$worktree_hash"
  done < <(git -C "$repo_root" diff --name-only HEAD)
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    case "$path" in "$operations_relative"|"$operations_relative"/*) continue ;; esac
    worktree_hash="$(git -C "$repo_root" hash-object --no-filters -- "$path" 2>/dev/null || printf absent)"
    printf 'untracked|%s|index=absent|worktree=%s\n' "$path" "$worktree_hash"
  done < <(git -C "$repo_root" ls-files --others --exclude-standard)
  exit 0
fi

# Incremental gate check. Gate owners record evidence, then this command checks
# its mission binding before work advances. G5 still consolidates every gate and
# performs the full applicability, ownership, deliverable and freshness checks.
if [ "${1:-}" = verify-gate ]; then
  shift
  manifest=''; repo=''; gate=''; scope_paths=(); operations_root=''
  while [ "$#" -gt 0 ]; do
    case "$1" in
      --manifest|--repo|--gate|--scope-path|--operations-root)
        [ "$#" -ge 2 ] || usage
        case "$1" in
          --manifest) manifest="$2" ;; --repo) repo="$2" ;; --gate) gate="$2" ;;
          --scope-path) scope_paths+=("$2") ;;
          --operations-root) operations_root="$2" ;;
        esac
        shift 2
        ;;
      *) usage ;;
    esac
  done
  [ -n "$manifest" ] && [ -n "$repo" ] && [ -n "$gate" ] || usage
  case "$gate" in G0|G1|G2|G3|G4) ;; *) usage ;; esac
  [ -r "$manifest" ] || blocked 'mission manifest is unreadable'
  [ -d "$repo" ] || blocked 'mission repository is missing'
  declare -A gate_value gate_activation_id gate_activation_mission gate_activation_status gate_activation_result
  while IFS= read -r line || [ -n "$line" ]; do
    [ -z "$line" ] && continue
    [[ "$line" = \#* ]] && continue
    if [[ "$line" = activation=* ]]; then
      IFS='|' read -r role first second status result evidence runtime_execution_id extra <<< "${line#activation=}"
      [ -n "${role:-}" ] && [ -n "${first:-}" ] && [ -n "${second:-}" ] && [ -n "${status:-}" ] && [ -n "${result:-}" ] && [ -n "${evidence:-}" ] && [ -z "${extra:-}" ] || blocked 'malformed activation record'
      # New records use role|delegation_id|mission|status|result|evidence.
      # v1 records used role|runtime_id|mission|...; this field was never
      # cryptographically authenticated and is treated only as an opaque trace.
      gate_activation_id["$role"]="$first"
      gate_activation_mission["$role"]="$second"
      gate_activation_status["$role"]="${status:-}"
      gate_activation_result["$role"]="${result:-}"
    elif [[ "$line" == *=* ]]; then
      key="${line%%=*}"; val="${line#*=}"
      [ -z "${gate_value[$key]+x}" ] || blocked "duplicate manifest field: $key"
      gate_value["$key"]="$val"
    else
      blocked 'malformed mission manifest line'
    fi
  done < "$manifest"

  for field in task_id pipeline repo_root remote branch upstream workspace "${gate,,}_status" "gate_evidence_${gate,,}"; do
    [ -n "${gate_value[$field]:-}" ] || blocked "mission manifest lacks $field"
  done
  [ "${gate_value[repo_root]}" = "$(git -C "$repo" rev-parse --show-toplevel)" ] || blocked 'mission repository mismatch'
  [ "${gate_value[workspace]}" = "${gate_value[repo_root]}" ] || blocked 'mission workspace mismatch'
  proof="${gate_value[gate_evidence_${gate,,}]}"
  [ -s "$proof" ] || blocked "gate evidence is missing: $gate"
  grep -Fqx "gate=$gate" "$proof" || blocked 'gate proof is misbound'
  grep -Fqx "task_id=${gate_value[task_id]}" "$proof" || blocked 'gate proof task mismatch'
  grep -Fqx "pipeline=${gate_value[pipeline]}" "$proof" || blocked 'gate proof pipeline mismatch'
  grep -Fqx 'subject=project' "$proof" || blocked 'gate proof subject mismatch'
  grep -Fqx "repo_root=${gate_value[repo_root]}" "$proof" || blocked 'gate proof repository mismatch'
  grep -Fqx "remote=${gate_value[remote]}" "$proof" || blocked 'gate proof remote mismatch'
  grep -Fqx "branch=${gate_value[branch]}" "$proof" || blocked 'gate proof branch mismatch'
  grep -Fqx "upstream=${gate_value[upstream]}" "$proof" || blocked 'gate proof upstream mismatch'
  grep -Fqx "workspace=${gate_value[workspace]}" "$proof" || blocked 'gate proof workspace mismatch'

  proof_source="$(awk -F= '$1 == "source" { print $2; exit }' "$proof")"
  proof_role="$(awk -F= '$1 == "role" { print $2; exit }' "$proof")"
  proof_id="$(awk -F= '$1 == "delegation_id" { print substr($0, index($0, "=") + 1); exit }' "$proof")"
  expected_result="${gate_value[${gate,,}_status]}"
  if [ "$expected_result" = NOT_APPLICABLE ]; then
    case "${gate_value[pipeline]}:$gate" in
      discovery:G2|discovery:G3|discovery:G4|audit:G2|recovery:G2|feature-development:G4|bug-resolution:G4) ;;
      *) blocked "$gate NOT_APPLICABLE is not allowed for this pipeline" ;;
    esac
    [ "$proof_source" = orchestrator-deterministic ] && [ "$proof_role" = orchestrator ] || blocked 'NOT_APPLICABLE proof must be deterministic orchestrator evidence'
    grep -Fqx 'result=NOT_APPLICABLE' "$proof" || blocked 'gate proof result mismatch'
    reason="${gate_value[${gate,,}_reason]:-}"
    [ -n "$reason" ] || blocked 'NOT_APPLICABLE requires a reason'
    grep -Fqx "reason=$reason" "$proof" || blocked 'gate proof reason mismatch'
    [ "${gate_value[gate_evidence_g1]:-}" ] || blocked 'NOT_APPLICABLE requires a G1 plan proof'
    grep -Fqx "planned_${gate,,}_status=NOT_APPLICABLE" "${gate_value[gate_evidence_g1]}" || blocked 'NOT_APPLICABLE was not planned at G1'
    grep -Fqx "planned_${gate,,}_reason=$reason" "${gate_value[gate_evidence_g1]}" || blocked 'NOT_APPLICABLE reason differs from G1'
    if [ "$gate" = G2 ]; then
      [ "${#scope_paths[@]}" -gt 0 ] || blocked 'G2 NOT_APPLICABLE requires scope paths'
      git -C "$repo" status --porcelain=v1 --untracked-files=all --ignored -- "${scope_paths[@]}" | grep -q . && blocked 'G2 NOT_APPLICABLE has an in-scope change'
    fi
    case "$gate" in
      G2)
        [ "${gate_value[implementation_delegation_id]:-${gate_value[implementation_owner]:-}}" = NONE ] || blocked 'G2 NOT_APPLICABLE has an implementation owner'
        case ",${gate_value[required_agents_g1]:-}," in *,backend,*|*,frontend,*) blocked 'G2 NOT_APPLICABLE conflicts with a required implementer' ;; esac
        ;;
      G3)
        [ "${gate_value[qa_delegation_id]:-${gate_value[qa_owner]:-}}" = NONE ] || blocked 'G3 NOT_APPLICABLE has a QA owner'
        case ",${gate_value[required_agents_g1]:-}," in *,qa,*) blocked 'G3 NOT_APPLICABLE conflicts with required QA' ;; esac
        ;;
      G4)
        [ "${gate_value[reviewer_delegation_id]:-${gate_value[reviewer_runtime_id]:-}}" = NONE ] || blocked 'G4 NOT_APPLICABLE has a Reviewer owner'
        case ",${gate_value[required_agents_g1]:-}," in *,reviewer,*) blocked 'G4 NOT_APPLICABLE conflicts with required Reviewer' ;; esac
        ;;
    esac
  else
    [ "$expected_result" = PASS ] || blocked 'gate has not passed'
    grep -Fqx 'result=PASS' "$proof" || blocked 'gate proof result is not PASS'
    case "$gate:$proof_source" in
      G0:orchestrator-deterministic)
        [ "$proof_role" = orchestrator ] || blocked 'G0 owner is not orchestrator'
        grep -Fqx 'check=sf-preflight' "$proof" || blocked 'G0 proof lacks deterministic preflight'
        ;;
      G1:native-delegation)
        case "$proof_role" in planner|software-architect) ;; *) blocked 'G1 owner must be Planner or Software Architect' ;; esac
        ;;
      G1:orchestrator-deterministic)
        [ "$(awk -F= '$1 == "simple_mini_plan" { print $2; exit }' "$proof")" = YES ] || blocked 'G1 mini-plan marker is missing'
        case ",${gate_value[required_agents_g1]:-}," in *,planner,*|*,software-architect,*) blocked 'orchestrator cannot replace a required G1 agent' ;; esac
        ;;
      G2:native-delegation)
        case "$proof_role" in backend|frontend) ;; *) blocked 'G2 owner must be an implementer' ;; esac
        ;;
      G3:native-delegation) [ "$proof_role" = qa ] || blocked 'G3 owner must be QA' ;;
      G4:native-delegation) [ "$proof_role" = reviewer ] || blocked 'G4 owner must be Reviewer' ;;
      G4:collector-attestation)
        attestation_file="$(awk -F= '$1 == "attestation_file" { print substr($0, index($0, "=") + 1); exit }' "$proof")"
        [ -s "$attestation_file" ] || blocked 'collector attestation is missing'
        "$SCRIPT_DIR/runtime-attestation.sh" verify "$attestation_file" --expected-diff "${gate_value[g4_fingerprint]:-}" >/dev/null \
          || blocked 'collector attestation is invalid'
        ;;
      *) blocked 'unsupported gate evidence source or owner' ;;
    esac
    if [ "$proof_source" = native-delegation ]; then
      [ -n "$proof_id" ] || blocked 'native proof lacks delegation_id'
      [ "${gate_activation_id[$proof_role]:-}" = "$proof_id" ] || blocked 'native proof delegation does not match activation'
      proof_mission="$(awk -F= '$1 == "mission" { print substr($0, index($0, "=") + 1); exit }' "$proof")"
      [ "${gate_activation_mission[$proof_role]:-}" = "$proof_mission" ] || blocked 'native proof mission does not match activation'
      [ "${gate_activation_status[$proof_role]:-}" = COMPLETED ] || blocked 'native activation is not COMPLETED'
      [ "${gate_activation_result[$proof_role]:-}" = PASS ] || blocked 'native activation result is not PASS'
      grep -Fqx 'status=COMPLETED' "$proof" || blocked 'native proof status is not COMPLETED'
      grep -Fqx 'result=PASS' "$proof" || blocked 'native proof result is not PASS'
      case "$gate" in
        G2)
          [ "$proof_id" = "${gate_value[implementation_delegation_id]:-${gate_value[implementation_owner]:-}}" ] || blocked 'G2 delegation does not match owner manifest field'
          ;;
        G3)
          [ "$proof_id" = "${gate_value[qa_delegation_id]:-${gate_value[qa_owner]:-}}" ] || blocked 'G3 delegation does not match owner manifest field'
          ;;
        G4)
          [ "$proof_id" = "${gate_value[reviewer_delegation_id]:-${gate_value[reviewer_runtime_id]:-}}" ] || blocked 'G4 delegation does not match owner manifest field'
          ;;
      esac
    fi
  fi
  if [ "$gate" = G0 ]; then
    # G0 evidence is never reusable after interruption; run the check again.
    "$SCRIPT_DIR/sf-preflight.sh" g0 --repo "$repo" --remote "${gate_value[remote]}" \
      --branch "${gate_value[branch]}" --upstream "${gate_value[upstream]}" \
      --workspace persistent --subject project >/dev/null || blocked 'G0 preflight failed on resume'
  fi
  if [ "$gate" = G4 ] && [ "$expected_result" = PASS ]; then
    [ "${#scope_paths[@]}" -gt 0 ] || blocked 'G4 verification requires scope paths'
    expected_fingerprint="${gate_value[g4_fingerprint]:-}"
    [ -n "$expected_fingerprint" ] || blocked 'G4 fingerprint is missing'
    proof_fingerprint="$(awk -F= '$1 == "diff_identity" { print $2; exit }' "$proof")"
    [ "$proof_fingerprint" = "$expected_fingerprint" ] || blocked 'G4 proof fingerprint mismatch'
    current_fingerprint="$({
      for path in "${scope_paths[@]}"; do
        printf 'path=%s\n' "$path"
        printf 'head='; git -C "$repo" rev-parse "HEAD:$path" 2>/dev/null || printf 'absent\n'
        printf 'head_diff='; git -C "$repo" diff --no-ext-diff --binary HEAD -- "$path" | sha256sum | awk '{print $1}'
        if [ -e "$repo/$path" ] || [ -L "$repo/$path" ]; then
          printf 'worktree='; git -C "$repo" hash-object --no-filters -- "$path"
        else
          printf 'worktree=absent\n'
        fi
      done
    } | sha256sum | awk '{print $1}')"
    [ "$current_fingerprint" = "$expected_fingerprint" ] || blocked 'G4 fingerprint is stale against current scope'
  fi
  printf 'PASS: verify-gate %s (mission-bound; runtime authentication not implied)\n' "$gate"
  exit 0
fi

[ "${1:-}" = g5 ] || usage
shift
repo=''; remote=''; branch=''; upstream=''; workspace=''; manifest=''; operations_root=''
deliverables=(); scope_paths=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --repo|--remote|--branch|--upstream|--workspace|--manifest|--deliverable|--scope-path|--operations-root)
      [ "$#" -ge 2 ] || usage
      case "$1" in
        --repo) repo="$2" ;; --remote) remote="$2" ;; --branch) branch="$2" ;;
        --upstream) upstream="$2" ;; --workspace) workspace="$2" ;;
        --manifest) manifest="$2" ;; --deliverable) deliverables+=("$2") ;;
        --scope-path) scope_paths+=("$2") ;;
        --operations-root) operations_root="$2" ;;
      esac
      shift 2
      ;;
    *) usage ;;
  esac
done
[ -n "$repo" ] && [ -n "$remote" ] && [ -n "$branch" ] && [ -n "$upstream" ] && [ -n "$workspace" ] && [ -n "$manifest" ] || usage
[ "${#scope_paths[@]}" -gt 0 ] || blocked 'task scope is empty'

resolve_existing_path() {
  local path="$1" parent name
  if [ -d "$path" ]; then
    (cd -- "$path" && pwd -P)
    return
  fi
  parent="$(dirname -- "$path")"
  name="$(basename -- "$path")"
  (cd -- "$parent" && printf '%s/%s\n' "$(pwd -P)" "$name")
}

repo_root="$(git -C "$repo" rev-parse --show-toplevel 2>/dev/null)" || blocked 'not a Git repository'
repo_root="$(resolve_existing_path "$repo_root")" || blocked 'Git root cannot be resolved'
expected_root="$(resolve_existing_path "$repo")" || blocked 'configured repository path cannot be resolved'
[ "$repo_root" = "$expected_root" ] || blocked "unexpected Git root: expected $expected_root, got $repo_root"
case "$manifest" in
  /*) ;;
  *) manifest="$repo_root/$manifest" ;;
esac
manifest="$(realpath -m -- "$manifest")" || blocked 'manifest path cannot be canonicalized'
[ -f "$manifest" ] || blocked "manifest is missing: $manifest"

operations_relative=''
operations_absolute=''
if [ -n "$operations_root" ]; then
  case "$operations_root" in
    /*) blocked 'operations root must be repository-relative' ;;
  esac
  case "/$operations_root/" in
    */../*) blocked 'operations root must remain within repository root' ;;
  esac
  [ "$operations_root" != . ] || blocked 'operations root cannot be repository root'
  operations_absolute="$(realpath -m -- "$repo_root/$operations_root")" || blocked 'operations root cannot be canonicalized'
  case "$operations_absolute" in
    "$repo_root"/*) operations_relative="${operations_absolute#"$repo_root"/}" ;;
    *) blocked 'operations root must remain within repository root' ;;
  esac
  [ -n "$operations_relative" ] || blocked 'operations root cannot be repository root'
  if [ -e "$repo_root/$operations_root" ] || [ -L "$repo_root/$operations_root" ]; then
    [ "$(cd -- "$repo_root/$operations_root" 2>/dev/null && pwd -P)" = "$operations_absolute" ] || blocked 'operations root must not escape through a symlink'
  fi
  git -C "$repo_root" ls-files -- "$operations_relative" | grep -q . && blocked 'operations root contains tracked files'
  git -C "$repo_root" check-ignore -q -- "$operations_relative" || blocked 'operations root is not ignored by Git'
fi

preflight_output="$({ "$SCRIPT_DIR/sf-preflight.sh" g0 --repo "$repo" --remote "$remote" --branch "$branch" --upstream "$upstream" --workspace "$workspace" --subject project; } 2>&1)" || blocked "SF-03 preflight failed: $preflight_output"
for deliverable in "${deliverables[@]}"; do
  "$SCRIPT_DIR/sf-preflight.sh" g5 --repo "$repo" --remote "$remote" --branch "$branch" --upstream "$upstream" --workspace "$workspace" --deliverable "$deliverable" >/dev/null 2>&1 || blocked "SF-03 deliverable check failed: $deliverable"
done

declare -A value activation_runtime activation_execution_id activation_mission activation_status activation_result activation_evidence
while IFS= read -r line || [ -n "$line" ]; do
  [ -z "$line" ] && continue
  [[ "$line" = \#* ]] && continue
  case "$line" in
    activation=*)
      IFS='|' read -r role runtime mission status result evidence runtime_execution_id extra <<< "${line#activation=}"
      [ -n "${role:-}" ] && [ -n "${runtime:-}" ] && [ -n "${mission:-}" ] && [ -n "${status:-}" ] && [ -n "${result:-}" ] && [ -n "${evidence:-}" ] && [ -z "${extra:-}" ] || blocked 'malformed activation record'
      [ -z "${activation_runtime[$role]+x}" ] || blocked "duplicate activation: $role"
      case "$status" in PENDING|RUNNING|COMPLETED|BLOCKED) ;; *) blocked "invalid agent execution status: $role" ;; esac
      case "$result" in NOT_RUN|PASS|FAIL|BLOCKED) ;; *) blocked "invalid agent result: $role" ;; esac
      activation_runtime["$role"]="$runtime"; activation_mission["$role"]="$mission"; activation_status["$role"]="$status"; activation_result["$role"]="$result"; activation_evidence["$role"]="$evidence"
      activation_execution_id["$role"]="${runtime_execution_id:-}"
      ;;
    *=*)
      key="${line%%=*}"; val="${line#*=}"
      [ -z "${value[$key]+x}" ] || blocked "duplicate manifest field: $key"
      value["$key"]="$val"
      ;;
    *) blocked "malformed manifest line: $line" ;;
  esac
done < "$manifest"

for field in manifest_version task_id pipeline repo_root branch upstream workspace diff_identity required_agents_g0 required_agents_g1 agents_version_g0 agents_version_g1 g4_fingerprint g5_status g5_technical_status human_validation g5_final_status g3_initial_status g3_final_status g3_transition_evidence; do
  [ -n "${value[$field]:-}" ] || blocked "required manifest field is missing: $field"
done
[ "${value[repo_root]}" = "$repo_root" ] || blocked 'manifest repository identity mismatch'
[ "${value[workspace]}" = "$repo_root" ] || blocked 'manifest workspace mismatch'
[ "${value[branch]}" = "$branch" ] || blocked 'manifest branch identity mismatch'
[ "${value[upstream]}" = "$upstream" ] || blocked 'manifest upstream identity mismatch'
[ "${value[manifest_version]}" = 1 ] || [ "${value[manifest_version]}" = 2 ] || blocked 'unsupported manifest version'
if [ "${value[manifest_version]}" = 2 ]; then
  for field in implementation_delegation_id qa_delegation_id reviewer_delegation_id; do
    [ -n "${value[$field]:-}" ] || blocked "required manifest field is missing: $field"
  done
  implementation_owner_id="${value[implementation_delegation_id]}"
  qa_owner_id="${value[qa_delegation_id]}"
  reviewer_owner_id="${value[reviewer_delegation_id]}"
else
  for field in implementation_owner qa_owner reviewer_runtime_id; do
    [ -n "${value[$field]:-}" ] || blocked "required manifest field is missing: $field"
  done
  # Historical v1 runtime_id fields are retained as opaque trace identifiers;
  # they have never been authenticated by this validator.
  implementation_owner_id="${value[implementation_owner]}"
  qa_owner_id="${value[qa_owner]}"
  reviewer_owner_id="${value[reviewer_runtime_id]}"
fi

if [ -n "$operations_relative" ]; then
  for path_key in gate_evidence_g0 gate_evidence_g1 gate_evidence_g2 gate_evidence_g3 gate_evidence_g4 g3_transition_evidence knowledge_manifest runtime_request runtime_result; do
    if [ -n "${value[$path_key]:-}" ]; then
      case "${value[$path_key]}" in
        /*) ;;
        *) value[$path_key]="$repo_root/${value[$path_key]}" ;;
      esac
    fi
  done
  for role in "${!activation_evidence[@]}"; do
    case "${activation_evidence[$role]}" in
      /*) ;;
      *) activation_evidence[$role]="$repo_root/${activation_evidence[$role]}" ;;
    esac
  done
  if [ "${value[manifest_version]}" = 2 ]; then
    [ "${value[operations_root]:-}" = "$operations_relative" ] || blocked 'manifest operations root mismatch'
  fi
  manifest_absolute="$(realpath -m -- "$manifest")" || blocked 'manifest path cannot be canonicalized'
  case "$manifest_absolute" in
    "$operations_absolute"/*) ;;
    *) blocked 'mission manifest must reside under operations root' ;;
  esac
  check_operations_path() {
    local candidate="$1" canonical
    [ -n "$candidate" ] || blocked 'operations evidence path is empty'
    case "$candidate" in
      /*) canonical="$(realpath -m -- "$candidate")" ;;
      *) canonical="$(realpath -m -- "$repo_root/$candidate")" ;;
    esac
    case "$canonical" in
      "$operations_absolute"/*) ;;
      *) blocked 'mission evidence must reside under operations root' ;;
    esac
  }
  for evidence_key in gate_evidence_g0 gate_evidence_g1 gate_evidence_g2 gate_evidence_g3 gate_evidence_g4 g3_transition_evidence; do
    check_operations_path "${value[$evidence_key]:-}"
  done
  for path_key in knowledge_manifest runtime_request runtime_result; do
    if [ -n "${value[$path_key]:-}" ]; then
      check_operations_path "${value[$path_key]}"
    fi
  done
  attestation_candidate=""
  if [ -n "${value[gate_evidence_g4]:-}" ] && [ -f "${value[gate_evidence_g4]}" ]; then
    attestation_candidate="$(awk -F= '$1 == "attestation_file" { print substr($0, index($0, "=") + 1); exit }' "${value[gate_evidence_g4]}")"
    if [ -n "$attestation_candidate" ]; then
      check_operations_path "$attestation_candidate"
    fi
  fi
  for role in "${!activation_evidence[@]}"; do
    check_operations_path "${activation_evidence[$role]}"
  done
fi

canonicalize_scope_path() {
  local path="$1" canonical relative
  case "$path" in
    /*) blocked "scope path must be repository-relative: $path" ;;
  esac
  case "/$path/" in
    */../*) blocked 'scope path must remain within repository root' ;;
  esac
  [ "$path" != . ] || blocked 'scope path cannot be repository root'
  canonical="$(realpath -m -- "$repo/$path")" || blocked "scope path cannot be canonicalized: $path"
  case "$canonical" in
    "$repo_root"/*) relative="${canonical#"$repo_root"/}" ;;
    *) blocked 'scope path must remain within repository root' ;;
  esac
  [ -n "$relative" ] || blocked 'scope path cannot be repository root'
  printf '%s\n' "$relative"
}

for index in "${!scope_paths[@]}"; do
  scope_paths[index]="$(canonicalize_scope_path "${scope_paths[index]}")"
  if [ -n "$operations_relative" ]; then
    case "${scope_paths[index]}/" in
      "$operations_relative"/*) blocked 'technical scope cannot include operations root' ;;
    esac
    case "$operations_relative/" in
      "${scope_paths[index]}/"*) blocked 'technical scope cannot contain operations root' ;;
    esac
  fi
done

path_in_boundary() {
  local path="$1" boundary="$2"
  if [ "$path" = "$boundary" ]; then return 0; fi
  case "$path" in "$boundary"/*) return 0 ;; esac
  return 1
}

compute_non_scope_status_digest() {
  local path index_hash worktree_hash
  {
    while IFS= read -r path; do
      [ -n "$path" ] || continue
      if [ -n "$operations_relative" ] && path_in_boundary "$path" "$operations_relative"; then continue; fi
      for scope_path in "${scope_paths[@]}"; do
        path_in_boundary "$path" "$scope_path" && continue 2
      done
      index_hash="$(git -C "$repo" rev-parse ":$path" 2>/dev/null || printf 'absent')"
      worktree_hash="$(git -C "$repo" hash-object --no-filters -- "$path" 2>/dev/null || printf 'absent')"
      printf 'tracked|%s|index=%s|worktree=%s\n' "$path" "$index_hash" "$worktree_hash"
    done < <(git -C "$repo" diff --name-only HEAD)
    while IFS= read -r path; do
      [ -n "$path" ] || continue
      if [ -n "$operations_relative" ] && path_in_boundary "$path" "$operations_relative"; then continue; fi
      for scope_path in "${scope_paths[@]}"; do
        path_in_boundary "$path" "$scope_path" && continue 2
      done
      worktree_hash="$(git -C "$repo" hash-object --no-filters -- "$path" 2>/dev/null || printf 'absent')"
      printf 'untracked|%s|index=absent|worktree=%s\n' "$path" "$worktree_hash"
    done < <(git -C "$repo" ls-files --others --exclude-standard)
  } | LC_ALL=C sort | sha256sum | awk '{print $1}'
}

if [ -n "$operations_relative" ]; then
  non_scope_status_digest="$(compute_non_scope_status_digest)"
else
  non_scope_status_digest=''
fi

required_g0="${value[required_agents_g0]:-}"; required_g1="${value[required_agents_g1]:-}"
[ -n "$required_g0" ] && [ -n "$required_g1" ] || blocked 'required agent list is missing'
[ "${value[agents_version_g0]:-}" -ge 1 ] 2>/dev/null || blocked 'G0 agent-list version is missing'
[ "${value[agents_version_g1]:-}" -ge "${value[agents_version_g0]}" ] 2>/dev/null || blocked 'G1 agent-list version is not monotonic'

contains_role() { case ",${1}," in *",$2,"*) return 0 ;; *) return 1 ;; esac; }
validate_role_list() {
  local list="$1" label="$2" role
  local -A seen=()
  IFS=',' read -r -a roles <<< "$list"
  [ "${#roles[@]}" -gt 0 ] || blocked "$label required agent list is empty"
  for role in "${roles[@]}"; do
    [ -n "$role" ] || blocked "empty $label required role"
    [ -z "${seen[$role]+x}" ] || blocked "duplicate $label required role: $role"
    seen["$role"]=1
  done
}
validate_role_list "$required_g0" G0
validate_role_list "$required_g1" G1
IFS=',' read -r -a g0_roles <<< "$required_g0"
IFS=',' read -r -a g1_roles <<< "$required_g1"
for role in "${g0_roles[@]}"; do
  [ -n "$role" ] || blocked 'empty G0 required role'
  if ! contains_role "$required_g1" "$role"; then
    IFS='|' read -r removal_kind removal_role _ <<< "${value[agent_change]:-}"
    [ "$removal_kind" = remove ] && [ "$removal_role" = "$role" ] || blocked "required role removed without requalification: $role"
  fi
done
if [ "$required_g0" != "$required_g1" ]; then
  [ "${value[agents_version_g1]}" -gt "${value[agents_version_g0]}" ] 2>/dev/null || blocked 'agent-list change is not versioned'
  [ "${value[agent_change]:-}" != '' ] || blocked 'agent-list change is not justified'
  IFS='|' read -r change_kind change_role change_reason change_requalification change_human <<< "${value[agent_change]}"
  [ -n "$change_role" ] && [ -n "$change_reason" ] || blocked 'invalid agent-list change record'
  case "$change_kind" in
    add)
      contains_role "$required_g1" "$change_role" || blocked 'justified addition is not in G1 list'
      ;;
    remove)
      contains_role "$required_g1" "$change_role" && blocked "unauthorized required role removal: $change_role"
      [ -n "$change_requalification" ] || blocked 'required role removal lacks requalification'
      [ "$change_human" = APPROVED ] || blocked 'required role removal lacks human approval'
      ;;
    *) blocked 'invalid agent-list change record' ;;
  esac
fi

for role in "${g1_roles[@]}"; do
  [ -n "${activation_runtime[$role]+x}" ] || blocked "required agent not activated: $role"
  [ "${activation_runtime[$role]}" != orchestrator ] || blocked "orchestrator cannot substitute for agent: $role"
  [ "${activation_status[$role]}" = COMPLETED ] || blocked "agent execution is not completed: $role"
  [ "${activation_result[$role]}" = PASS ] || blocked "agent result is not PASS: $role"
  evidence="${activation_evidence[$role]}"
  [ -s "$evidence" ] || blocked "execution evidence is missing: $role"
  if grep -Fqx 'source=native-delegation' "$evidence"; then
    grep -Fqx "role=$role" "$evidence" || blocked "native evidence role mismatch: $role"
    if [ "${value[manifest_version]}" = 2 ]; then
      grep -Fqx "delegation_id=${activation_runtime[$role]}" "$evidence" || blocked "native evidence delegation mismatch: $role"
    else
      grep -Fqx "runtime_id=${activation_runtime[$role]}" "$evidence" || blocked "legacy native evidence trace mismatch: $role"
    fi
    grep -Fqx "mission=${activation_mission[$role]}" "$evidence" || blocked "native evidence mission mismatch: $role"
    grep -Fqx "status=${activation_status[$role]}" "$evidence" || blocked "native evidence status mismatch: $role"
    grep -Fqx 'result=PASS' "$evidence" || blocked "native evidence result is not PASS: $role"
    grep -Fqx "task_id=${value[task_id]}" "$evidence" || blocked "native evidence task mismatch: $role"
    grep -Fqx "pipeline=${value[pipeline]}" "$evidence" || blocked "native evidence pipeline mismatch: $role"
  elif [ "$role" = reviewer ] && grep -Fqx 'source=collector-attestation' "$evidence"; then
    "$SCRIPT_DIR/runtime-attestation.sh" verify "$evidence" --expected-diff "${value[g4_fingerprint]}" >/dev/null \
      || blocked 'collector attestation is invalid: reviewer'
    grep -Fqx "task_id=${value[task_id]}" "$evidence" || blocked 'collector attestation task mismatch: reviewer'
    grep -Fqx "pipeline=${value[pipeline]}" "$evidence" || blocked 'collector attestation pipeline mismatch: reviewer'
    if [ "${value[manifest_version]}" = 2 ]; then
      grep -Fqx "delegation_id=${activation_runtime[$role]}" "$evidence" || blocked 'collector attestation delegation mismatch: reviewer'
      if [ -n "${activation_execution_id[$role]:-}" ]; then
        grep -Fqx "runtime_id=${activation_execution_id[$role]}" "$evidence" || blocked 'collector runtime execution ID mismatch: reviewer'
      fi
    else
      grep -Fqx "runtime_id=${activation_runtime[$role]}" "$evidence" || blocked 'legacy collector trace mismatch: reviewer'
    fi
    grep -Fqx "mission=${activation_mission[$role]}" "$evidence" || blocked 'collector attestation mission mismatch: reviewer'
  else
    blocked "unsupported execution evidence source: $role"
  fi
done

for role in "${!activation_runtime[@]}"; do
  if [ "$role" = reviewer ] && [ "${value[g4_status]:-}" = PASS ]; then
    contains_role "$required_g1" reviewer || blocked 'Reviewer is not in the G1 required agent list'
  fi
  contains_role "$required_g1" "$role" || blocked "activation is not required at G1: $role"
done

reviewer_runtime="${activation_runtime[reviewer]:-}"
if [ "${value[g4_status]:-}" = PASS ]; then
  contains_role "$required_g1" reviewer || blocked 'Reviewer is not in the G1 required agent list'
  [ -n "$reviewer_runtime" ] || blocked 'Reviewer is required when G4 is PASS'
  [ "$reviewer_runtime" != orchestrator ] || blocked 'Reviewer cannot be the orchestrator'
  [ "$reviewer_runtime" != "$implementation_owner_id" ] || blocked 'Reviewer participated in implementation'
  [ "$reviewer_runtime" != "$qa_owner_id" ] || blocked 'Reviewer participated in QA'
  [ "$reviewer_owner_id" = "$reviewer_runtime" ] || blocked 'Reviewer delegation record mismatch'
elif [ "${value[g4_status]:-}" != NOT_APPLICABLE ]; then
  blocked 'G4 status must be PASS or NOT_APPLICABLE'
fi

pipeline="${value[pipeline]:-}"
gate_allowed_na() {
  local gate="$1"
  case "$pipeline:$gate" in
    discovery:g2|discovery:g3|discovery:g4|audit:g2|recovery:g2|feature-development:g4|bug-resolution:g4) return 0 ;;
    *) return 1 ;;
  esac
}
gate_reason() { printf '%s' "${value[$1_reason]:-}"; }
gate_proof_source_allowed() {
  local gate="$1" source="$2" gate_status="${value[$1_status]:-}"
  case "$gate:$gate_status:$source" in
    g0:PASS:orchestrator-deterministic|g1:PASS:orchestrator-deterministic) return 0 ;;
    g1:PASS:native-delegation|g2:PASS:native-delegation|g3:PASS:native-delegation|g4:PASS:native-delegation|g4:PASS:collector-attestation) return 0 ;;
    g2:NOT_APPLICABLE:orchestrator-deterministic|g3:NOT_APPLICABLE:orchestrator-deterministic|g4:NOT_APPLICABLE:orchestrator-deterministic) return 0 ;;
    *) return 1 ;;
  esac
}
gate_proof_owner_valid() {
  local gate="$1" source="$2" proof="$3" proof_role proof_runtime proof_mission activation_role attestation_file
  proof_role="$(awk -F= '$1 == "role" { print $2; exit }' "$proof")"
  if [ "$source" = orchestrator-deterministic ]; then
    proof_runtime=orchestrator
  elif [ "${value[manifest_version]}" = 2 ]; then
    proof_runtime="$(awk -F= '$1 == "delegation_id" { print substr($0, index($0, "=") + 1); exit }' "$proof")"
  else
    proof_runtime="$(awk -F= '$1 == "runtime_id" { print substr($0, index($0, "=") + 1); exit }' "$proof")"
  fi
  proof_mission="$(awk -F= '$1 == "mission" { print substr($0, index($0, "=") + 1); exit }' "$proof")"
  if [ "${value[${gate}_status]:-}" = NOT_APPLICABLE ]; then
    [ "$source" = orchestrator-deterministic ] || blocked "$gate NOT_APPLICABLE proof must be from the orchestrator"
      [ "$proof_role" = orchestrator ] || blocked "$gate NOT_APPLICABLE proof owner is not the orchestrator"
      if [ "${value[manifest_version]}" = 2 ]; then
        [ "$proof_runtime" = orchestrator ] || blocked "$gate NOT_APPLICABLE proof lacks orchestrator owner"
      else
        [ "$proof_runtime" = orchestrator ] || blocked "$gate NOT_APPLICABLE proof lacks legacy orchestrator trace"
      fi
    return 0
  fi
  case "$gate:$source:${value[${gate}_status]:-}" in
    g0:orchestrator-deterministic:PASS)
      grep -Fqx 'check=sf-preflight' "$proof" || blocked 'G0 evidence lacks sf-preflight check'
      [ "$proof_role" = orchestrator ] && [ "$proof_runtime" = orchestrator ] || blocked 'G0 evidence owner is not the orchestrator'
      ;;
    g0:*) blocked 'G0 evidence must come from orchestrator preflight' ;;
    g1:orchestrator-deterministic:PASS)
      grep -Fqx 'simple_mini_plan=YES' "$proof" || blocked 'G1 orchestrator evidence lacks simple mini-plan marker'
      if contains_role "$required_g1" planner; then blocked 'G1 orchestrator cannot replace a required Planner'; fi
      if contains_role "$required_g1" software-architect; then blocked 'G1 orchestrator cannot replace a required Software Architect'; fi
      [ "$proof_role" = orchestrator ] && [ "$proof_runtime" = orchestrator ] || blocked 'G1 mini-plan evidence owner is not the orchestrator'
      ;;
    g1:native-delegation:PASS)
      [ "$proof_role" = planner ] || [ "$proof_role" = software-architect ] || blocked 'G1 evidence owner is not Planner or Software Architect'
      activation_role="$proof_role"
      [ "${activation_runtime[$activation_role]:-}" = "$proof_runtime" ] || blocked 'G1 delegation does not match owner activation'
      [ "${activation_mission[$activation_role]:-}" = "$proof_mission" ] || blocked 'G1 evidence mission does not match owner activation'
      ;;
    g2:native-delegation:PASS)
      [ "$proof_role" = backend ] || [ "$proof_role" = frontend ] || blocked 'G2 evidence owner is not an implementer'
      [ "$proof_runtime" = "$implementation_owner_id" ] || blocked 'G2 evidence does not match implementation owner'
      [ "${activation_runtime[$proof_role]:-}" = "$proof_runtime" ] || blocked 'G2 delegation does not match implementer activation'
      [ "${activation_mission[$proof_role]:-}" = "$proof_mission" ] || blocked 'G2 evidence mission does not match implementer activation'
      ;;
    g3:native-delegation:PASS)
      [ "$proof_role" = qa ] || blocked 'G3 evidence owner is not QA'
      [ "$proof_runtime" = "$qa_owner_id" ] || blocked 'G3 evidence does not match QA owner'
      [ "${activation_runtime[qa]:-}" = "$proof_runtime" ] || blocked 'G3 delegation does not match QA activation'
      [ "${activation_mission[qa]:-}" = "$proof_mission" ] || blocked 'G3 evidence mission does not match QA activation'
      ;;
    g4:native-delegation:PASS)
      [ "$proof_role" = reviewer ] || blocked 'G4 evidence owner is not Reviewer'
      [ "$proof_runtime" = "$reviewer_owner_id" ] || blocked 'G4 evidence does not match Reviewer owner'
      [ "${activation_runtime[reviewer]:-}" = "$proof_runtime" ] || blocked 'G4 delegation does not match Reviewer activation'
      [ "${activation_mission[reviewer]:-}" = "$proof_mission" ] || blocked 'G4 evidence mission does not match Reviewer activation'
      ;;
    g4:collector-attestation:PASS)
      attestation_file="$(awk -F= '$1 == "attestation_file" { print substr($0, index($0, "=") + 1); exit }' "$proof")"
      [ -s "$attestation_file" ] || blocked 'G4 collector attestation file is missing'
      proof_role="$(awk -F= '$1 == "role" { print $2; exit }' "$attestation_file")"
      proof_runtime="$(awk -F= '$1 == "runtime_id" { print substr($0, index($0, "=") + 1); exit }' "$attestation_file")"
      proof_mission="$(awk -F= '$1 == "mission" { print substr($0, index($0, "=") + 1); exit }' "$attestation_file")"
      [ "$proof_role" = reviewer ] || blocked 'G4 collector evidence owner is not Reviewer'
      if [ "${value[manifest_version]}" = 1 ]; then
        [ "$proof_runtime" = "$reviewer_owner_id" ] || blocked 'legacy G4 collector trace does not match Reviewer owner'
        [ "${activation_runtime[reviewer]:-}" = "$proof_runtime" ] || blocked 'legacy G4 collector trace does not match Reviewer activation'
      fi
      [ "${activation_mission[reviewer]:-}" = "$proof_mission" ] || blocked 'G4 collector evidence mission does not match Reviewer activation'
      ;;
  esac
}

for gate in g0 g1 g2 g3 g4; do
  gate_status="${value[${gate}_status]:-}"
  gate_not_applicable=0
  if [ "$gate_status" = NOT_APPLICABLE ]; then
    if ! gate_allowed_na "$gate"; then
      if [ "$gate" = g2 ] && [ "$pipeline" != audit ] && [ "$pipeline" != discovery ] && [ "$pipeline" != recovery ]; then
        blocked 'G2 NOT_APPLICABLE is only allowed for the audit pipeline'
      fi
      blocked "$gate NOT_APPLICABLE is not allowed for pipeline $pipeline"
    fi
    gate_reason_value="$(gate_reason "$gate")"
    if [ -z "$gate_reason_value" ]; then
      if [ "$gate" = g2 ]; then blocked 'G2 NOT_APPLICABLE requires a justification'; fi
      blocked "$gate NOT_APPLICABLE requires a justification"
    fi
    if [ "$gate" = g2 ] && git -C "$repo" status --porcelain=v1 --untracked-files=all --ignored -- "${scope_paths[@]}" | grep -q .; then
      blocked 'G2 NOT_APPLICABLE requires no in-scope implementation change'
    fi
    case "$gate" in
      g2)
        [ "$implementation_owner_id" = NONE ] || blocked 'G2 NOT_APPLICABLE has an implementation owner'
        if contains_role "$required_g1" backend || contains_role "$required_g1" frontend; then
          blocked 'G2 NOT_APPLICABLE conflicts with a required implementer'
        fi
        ;;
      g3)
        [ "$qa_owner_id" = NONE ] || blocked 'G3 NOT_APPLICABLE has a QA owner'
        if contains_role "$required_g1" qa; then blocked 'G3 NOT_APPLICABLE conflicts with required QA'; fi
        ;;
      g4)
        [ "$reviewer_owner_id" = NONE ] || blocked 'G4 NOT_APPLICABLE has a Reviewer owner'
        if contains_role "$required_g1" reviewer; then blocked 'G4 NOT_APPLICABLE conflicts with required Reviewer'; fi
        ;;
    esac
    gate_not_applicable=1
  else
    [ "$gate_status" = PASS ] || blocked "required gate is not PASS: $gate"
  fi
  proof="${value[gate_evidence_${gate}]:-}"
  [ -s "$proof" ] || blocked "gate evidence is missing: $gate"
  expected_gate="$(printf '%s' "$gate" | tr '[:lower:]' '[:upper:]')"
  proof_source="$(awk -F= '$1 == "source" { print $2; exit }' "$proof")"
  gate_proof_source_allowed "$gate" "$proof_source" || blocked "unsupported gate evidence source: $gate"
  gate_proof_owner_valid "$gate" "$proof_source" "$proof"
  if [ "$proof_source" = collector-attestation ]; then
    attestation_file="$(awk -F= '$1 == "attestation_file" { print substr($0, index($0, "=") + 1); exit }' "$proof")"
    [ -n "$attestation_file" ] || blocked 'G4 collector attestation file is missing'
    "$SCRIPT_DIR/runtime-attestation.sh" verify "$attestation_file" --expected-diff "${value[g4_fingerprint]}" >/dev/null \
      || blocked 'G4 collector attestation is invalid'
  fi
  grep -Fqx "gate=$expected_gate" "$proof" || blocked "gate evidence is misbound: $gate"
  grep -Fqx "task_id=${value[task_id]}" "$proof" || blocked "gate evidence task mismatch: $gate"
  grep -Fqx "pipeline=${value[pipeline]}" "$proof" || blocked "gate evidence pipeline mismatch: $gate"
  grep -Fqx 'subject=project' "$proof" || blocked "gate evidence subject mismatch: $gate"
  grep -Fqx "repo_root=$repo_root" "$proof" || blocked "gate evidence repository mismatch: $gate"
  grep -Fqx "remote=$remote" "$proof" || blocked "gate evidence remote mismatch: $gate"
  grep -Fqx "branch=$branch" "$proof" || blocked "gate evidence branch mismatch: $gate"
  grep -Fqx "upstream=$upstream" "$proof" || blocked "gate evidence upstream mismatch: $gate"
  grep -Fqx "workspace=$repo_root" "$proof" || blocked "gate evidence workspace mismatch: $gate"
  if [ "$gate" = g0 ] && [ -n "${value[knowledge_manifest]:-}" ]; then
    grep -Fqx "knowledge_manifest=${value[knowledge_manifest]}" "$proof" || blocked 'G0 knowledge evidence is not linked to the Knowledge Loop manifest'
  fi
  if [ "$gate_not_applicable" -eq 1 ]; then
    if ! grep -Fqx 'result=NOT_APPLICABLE' "$proof"; then
      if [ "$gate" = g2 ]; then blocked 'G2 NOT_APPLICABLE evidence result is not matching'; fi
      blocked "$gate NOT_APPLICABLE evidence result is not matching"
    fi
    if ! grep -Fqx "reason=$gate_reason_value" "$proof"; then
      if [ "$gate" = g2 ]; then blocked 'G2 NOT_APPLICABLE evidence justification is not matching'; fi
      blocked "$gate NOT_APPLICABLE evidence justification is not matching"
    fi
    if [ "$gate" = g2 ] && ! grep -Fqx 'scope_change=NONE' "$proof"; then
      blocked 'G2 NOT_APPLICABLE evidence must declare no scope change'
    fi
    g1_proof="${value[gate_evidence_g1]}"
    grep -Fqx "planned_${gate}_status=NOT_APPLICABLE" "$g1_proof" || blocked "$gate NOT_APPLICABLE was not planned at G1"
    grep -Fqx "planned_${gate}_reason=$gate_reason_value" "$g1_proof" || blocked "$gate NOT_APPLICABLE reason does not match G1 plan"
  else
    grep -Fqx 'result=PASS' "$proof" || blocked "gate evidence result is not PASS: $gate"
  fi
  if [ "$gate" = g4 ]; then
    grep -Fqx "diff_identity=${value[g4_fingerprint]}" "$proof" || blocked 'G4 evidence diff fingerprint mismatch'
  fi
done

if [ -n "$operations_relative" ]; then
  baseline_path="$(awk -F= '$1 == "status_baseline" { print substr($0, index($0, "=") + 1); exit }' "${value[gate_evidence_g0]}")"
  [ -n "$baseline_path" ] || blocked 'G0 status baseline is missing'
  case "$baseline_path" in
    /*) baseline_absolute="$(realpath -m -- "$baseline_path")" ;;
    *) baseline_absolute="$(realpath -m -- "$repo_root/$baseline_path")" ;;
  esac
  case "$baseline_absolute" in "$operations_absolute"/*) ;; *) blocked 'status baseline must reside under operations root' ;; esac
  [ -f "$baseline_absolute" ] && [ -r "$baseline_absolute" ] || blocked 'status baseline is missing'
  baseline_sha="$(sha256sum "$baseline_absolute" | awk '{print $1}')"
  recorded_baseline_sha="$(awk -F= '$1 == "status_baseline_sha256" { print substr($0, index($0, "=") + 1); exit }' "${value[gate_evidence_g0]}")"
  [ -n "$recorded_baseline_sha" ] || blocked 'G0 status baseline digest is missing'
  [ "$recorded_baseline_sha" = "$baseline_sha" ] || blocked 'G0 status baseline digest mismatch'
  baseline_digest="$(while IFS= read -r line; do
    path="${line#*|}"; path="${path%%|*}"
    [ -n "$path" ] || continue
    for scope_path in "${scope_paths[@]}"; do path_in_boundary "$path" "$scope_path" && continue 2; done
    printf '%s\n' "$line"
  done < "$baseline_absolute" | LC_ALL=C sort | sha256sum | awk '{print $1}')"
  [ "$baseline_digest" = "$non_scope_status_digest" ] || blocked 'non-scope status changed since G0'
fi

# When a mission declares a Knowledge Loop manifest, validate it as part of G5.
# Existing missions without knowledge obligations retain the historical gate path.
if [ -n "${value[knowledge_manifest]:-}" ]; then
  [ -f "${value[knowledge_manifest]}" ] || blocked 'declared Knowledge Loop manifest is missing'
  "$SCRIPT_DIR/knowledge-loop-check.sh" validate --manifest "${value[knowledge_manifest]}" --repo "$repo" >/dev/null \
    || blocked 'Knowledge Loop evidence is not conformant'
  knowledge_roles="$(awk -F= '$1 == "activated_roles" { print $2; exit }' "${value[knowledge_manifest]}")"
  [ -n "$knowledge_roles" ] || blocked 'Knowledge Loop activated role list is missing'
  expected_roles="$(printf '%s\n' "${g1_roles[@]}" | sort | paste -sd, -)"
  actual_roles="$(printf '%s' "$knowledge_roles" | tr ',' '\n' | sed '/^$/d' | sort | paste -sd, -)"
  [ "$actual_roles" = "$expected_roles" ] || blocked 'Knowledge Loop roles do not match actual G1 activations'
  knowledge_g5="$(awk -F= '$1 == "g5_status" { print $2; exit }' "${value[knowledge_manifest]}")"
  [ "$knowledge_g5" = "${value[g5_status]}" ] || blocked 'Knowledge Loop G5 status does not match the Factory manifest'
elif [ "${value[manifest_version]}" -ge 2 ] 2>/dev/null; then
  blocked 'manifest v2 requires a Knowledge Loop manifest'
fi

case "${value[g3_initial_status]}:${value[g3_final_status]}" in
  PASS:PASS) ;;
  NOT_APPLICABLE:NOT_APPLICABLE)
    [ "${value[g3_status]}" = NOT_APPLICABLE ] || blocked 'G3 applicability status is inconsistent'
    ;;
  BLOCKED:PASS|FAIL:PASS|NOT_RUN:PASS)
    transition="${value[g3_transition_evidence]}"
    [ -s "$transition" ] || blocked 'G3 transition evidence is missing'
    grep -Fqx 'source=native-delegation' "$transition" || blocked 'G3 transition evidence source is invalid'
    grep -Fqx 'gate=G3' "$transition" || blocked 'G3 transition evidence is misbound'
    grep -Fqx "task_id=${value[task_id]}" "$transition" || blocked 'G3 transition evidence task mismatch'
    grep -Fqx "pipeline=${value[pipeline]}" "$transition" || blocked 'G3 transition evidence pipeline mismatch'
    grep -Fqx "transition_from=${value[g3_initial_status]}" "$transition" || blocked 'G3 transition origin is not recorded'
    grep -Fqx 'transition_to=PASS' "$transition" || blocked 'G3 transition destination is not PASS'
    grep -q '^transition_reason=.' "$transition" || blocked 'G3 transition reason is missing'
    ;;
  *) blocked 'invalid G3 transition status' ;;
esac

manifest_scope="${value[scope_path]:-}"
[ -n "$manifest_scope" ] || blocked 'manifest scope is missing'
manifest_scope_expected="$(IFS=,; printf '%s' "${scope_paths[*]}")"
[ "$manifest_scope" = "$manifest_scope_expected" ] || blocked 'manifest scope does not match the requested scope'

current_fingerprint="$({
  for path in "${scope_paths[@]}"; do
    printf 'path=%s\n' "$path"
    printf 'head='; git -C "$repo" rev-parse "HEAD:$path" 2>/dev/null || printf 'absent\n'
    printf 'head_diff='; git -C "$repo" diff --no-ext-diff --binary HEAD -- "$path" | sha256sum | awk '{print $1}'
    if [ -e "$repo/$path" ] || [ -L "$repo/$path" ]; then
      printf 'worktree='; git -C "$repo" hash-object --no-filters -- "$path"
    else
      printf 'worktree=absent\n'
    fi
  done
} | sha256sum | awk '{print $1}')"
for path in "${scope_paths[@]}"; do
  git -C "$repo" ls-files --unmerged -- "$path" | grep -q . && blocked "index has unmerged entries: $path"
done
[ "${value[g4_fingerprint]:-}" = "$current_fingerprint" ] || blocked 'G4 diff fingerprint is stale or mismatched'
[ "${value[diff_identity]:-}" = "$current_fingerprint" ] || blocked 'manifest diff identity is stale or mismatched'
grep -Fqx "diff_identity=$current_fingerprint" "${value[gate_evidence_g4]}" || blocked 'G4 evidence diff fingerprint mismatch'
[ "${value[g5_status]:-}" = READY ] || blocked 'G5 evidence is not ready'
[ "${value[g5_technical_status]:-}" = READY ] || blocked 'G5 technical status is not ready'
case "${value[human_validation]}:${value[g5_final_status]}" in
  PENDING:PENDING) ;;
  APPROVED:APPROVED) ;;
  REJECTED:*) blocked 'human validation rejected G5' ;;
  *) blocked 'human validation and G5 final status are inconsistent' ;;
esac

printf '%s\n' "$preflight_output"
printf '%s\n' 'manifest=conformant'
printf '%s\n' 'execution_evidence=native-or-collector-attestation-artifacts-present'
printf '%s\n' 'technical_guarantee=Git-scope-field-and-collector-attestation-consistency'
printf '%s\n' "content_fingerprint=$current_fingerprint"
if [ -n "$operations_relative" ]; then
  printf '%s\n' "non_scope_status_digest=$non_scope_status_digest"
fi
printf '%s\n' 'index_control=unmerged-entry-check-separate-from-content-fingerprint'
printf '%s\n' 'limitation=runtime-authenticity-is-not-cryptographically-verifiable-by-this-repository'
printf '%s\n' 'PASS: g5-technical'
if [ "${value[human_validation]}" = APPROVED ]; then
  printf '%s\n' 'PASS: g5-final'
else
  printf '%s\n' 'g5-final=PENDING-human-validation'
fi
