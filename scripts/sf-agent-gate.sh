#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage: sf-agent-gate.sh g5 --repo PATH --remote URL --branch NAME --upstream REF
  --workspace persistent|temporary --manifest PATH --scope-path PATH
  [--deliverable PATH ...]
EOF
  exit 2
}

blocked() {
  printf 'BLOCKED: %s\n' "$1" >&2
  exit 1
}

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

[ "${1:-}" = g5 ] || usage
shift
repo=''; remote=''; branch=''; upstream=''; workspace=''; manifest=''
deliverables=(); scope_paths=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --repo|--remote|--branch|--upstream|--workspace|--manifest|--deliverable|--scope-path)
      [ "$#" -ge 2 ] || usage
      case "$1" in
        --repo) repo="$2" ;; --remote) remote="$2" ;; --branch) branch="$2" ;;
        --upstream) upstream="$2" ;; --workspace) workspace="$2" ;;
        --manifest) manifest="$2" ;; --deliverable) deliverables+=("$2") ;;
        --scope-path) scope_paths+=("$2") ;;
      esac
      shift 2
      ;;
    *) usage ;;
  esac
done
[ -n "$repo" ] && [ -n "$remote" ] && [ -n "$branch" ] && [ -n "$upstream" ] && [ -n "$workspace" ] && [ -n "$manifest" ] || usage
[ -f "$manifest" ] || blocked "manifest is missing: $manifest"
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

preflight_output="$({ "$SCRIPT_DIR/sf-preflight.sh" g0 --repo "$repo" --remote "$remote" --branch "$branch" --upstream "$upstream" --workspace "$workspace" --subject project; } 2>&1)" || blocked "SF-03 preflight failed: $preflight_output"
for deliverable in "${deliverables[@]}"; do
  "$SCRIPT_DIR/sf-preflight.sh" g5 --repo "$repo" --remote "$remote" --branch "$branch" --upstream "$upstream" --workspace "$workspace" --deliverable "$deliverable" >/dev/null 2>&1 || blocked "SF-03 deliverable check failed: $deliverable"
done

declare -A value activation_runtime activation_mission activation_status activation_result activation_evidence
while IFS= read -r line || [ -n "$line" ]; do
  [ -z "$line" ] && continue
  [[ "$line" = \#* ]] && continue
  case "$line" in
    activation=*)
      IFS='|' read -r role runtime mission status result evidence extra <<< "${line#activation=}"
      [ -n "${role:-}" ] && [ -n "${runtime:-}" ] && [ -n "${mission:-}" ] && [ -n "${status:-}" ] && [ -n "${result:-}" ] && [ -n "${evidence:-}" ] && [ -z "${extra:-}" ] || blocked 'malformed activation record'
      [ -z "${activation_runtime[$role]+x}" ] || blocked "duplicate activation: $role"
      case "$status" in PENDING|RUNNING|COMPLETED|BLOCKED) ;; *) blocked "invalid agent execution status: $role" ;; esac
      case "$result" in NOT_RUN|PASS|FAIL|BLOCKED) ;; *) blocked "invalid agent result: $role" ;; esac
      activation_runtime["$role"]="$runtime"; activation_mission["$role"]="$mission"; activation_status["$role"]="$status"; activation_result["$role"]="$result"; activation_evidence["$role"]="$evidence"
      ;;
    *=*)
      key="${line%%=*}"; val="${line#*=}"
      [ -z "${value[$key]+x}" ] || blocked "duplicate manifest field: $key"
      value["$key"]="$val"
      ;;
    *) blocked "malformed manifest line: $line" ;;
  esac
done < "$manifest"

for field in manifest_version task_id pipeline repo_root branch upstream workspace diff_identity required_agents_g0 required_agents_g1 agents_version_g0 agents_version_g1 implementation_owner qa_owner reviewer_runtime_id g4_fingerprint g5_status g5_technical_status human_validation g5_final_status g3_initial_status g3_final_status g3_transition_evidence; do
  [ -n "${value[$field]:-}" ] || blocked "required manifest field is missing: $field"
done
[ "${value[repo_root]}" = "$repo_root" ] || blocked 'manifest repository identity mismatch'
[ "${value[workspace]}" = "$repo_root" ] || blocked 'manifest workspace mismatch'
[ "${value[branch]}" = "$branch" ] || blocked 'manifest branch identity mismatch'
[ "${value[upstream]}" = "$upstream" ] || blocked 'manifest upstream identity mismatch'
[ "${value[manifest_version]}" = 1 ] || [ "${value[manifest_version]}" = 2 ] || blocked 'unsupported manifest version'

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
done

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
contains_role "$required_g1" reviewer || blocked 'Reviewer is not in the G1 required agent list'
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
    grep -Fqx "runtime_id=${activation_runtime[$role]}" "$evidence" || blocked "native evidence identity mismatch: $role"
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
    grep -Fqx "runtime_id=${activation_runtime[$role]}" "$evidence" || blocked 'collector attestation identity mismatch: reviewer'
    grep -Fqx "mission=${activation_mission[$role]}" "$evidence" || blocked 'collector attestation mission mismatch: reviewer'
  else
    blocked "unsupported execution evidence source: $role"
  fi
done

for role in "${!activation_runtime[@]}"; do
  contains_role "$required_g1" "$role" || blocked "activation is not required at G1: $role"
done

reviewer_runtime="${activation_runtime[reviewer]:-}"
[ -n "$reviewer_runtime" ] || blocked 'Reviewer is required and not activated'
[ "$reviewer_runtime" != orchestrator ] || blocked 'Reviewer cannot be the orchestrator'
[ "$reviewer_runtime" != "${value[implementation_owner]:-}" ] || blocked 'Reviewer participated in implementation'
[ "$reviewer_runtime" != "${value[qa_owner]:-}" ] || blocked 'Reviewer participated in QA'
[ "${value[reviewer_runtime_id]:-}" = "$reviewer_runtime" ] || blocked 'Reviewer identity record mismatch'

for gate in g0 g1 g2 g3 g4; do
  [ "${value[${gate}_status]:-}" = PASS ] || blocked "required gate is not PASS: $gate"
  proof="${value[gate_evidence_${gate}]:-}"
  [ -s "$proof" ] || blocked "gate evidence is missing: $gate"
  expected_gate="$(printf '%s' "$gate" | tr '[:lower:]' '[:upper:]')"
  if grep -Fqx 'source=native-delegation' "$proof"; then
    :
  elif [ "$gate" = g4 ] && grep -Fqx 'source=collector-attestation' "$proof"; then
    attestation_file="$(awk -F= '$1 == "attestation_file" { print substr($0, index($0, "=") + 1); exit }' "$proof")"
    [ -n "$attestation_file" ] || blocked 'G4 collector attestation file is missing'
    "$SCRIPT_DIR/runtime-attestation.sh" verify "$attestation_file" --expected-diff "${value[g4_fingerprint]}" >/dev/null \
      || blocked 'G4 collector attestation is invalid'
  else
    blocked "gate evidence source is invalid: $gate"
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
  grep -Fqx 'result=PASS' "$proof" || blocked "gate evidence result is not PASS: $gate"
  if [ "$gate" = g4 ]; then
    grep -Fqx "diff_identity=${value[g4_fingerprint]}" "$proof" || blocked 'G4 evidence diff fingerprint mismatch'
  fi
done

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
printf '%s\n' 'index_control=unmerged-entry-check-separate-from-content-fingerprint'
printf '%s\n' 'limitation=runtime-authenticity-is-not-cryptographically-verifiable-by-this-repository'
printf '%s\n' 'PASS: g5-technical'
if [ "${value[human_validation]}" = APPROVED ]; then
  printf '%s\n' 'PASS: g5-final'
else
  printf '%s\n' 'g5-final=PENDING-human-validation'
fi
