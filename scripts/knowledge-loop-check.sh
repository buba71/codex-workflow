#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf 'Usage: %s validate --manifest FILE --repo ROOT\n' "$0" >&2
  exit 2
}
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"

blocked() {
  printf 'BLOCKED: %s\n' "$1" >&2
  exit 1
}

[[ ${1:-} == validate ]] || usage
shift
manifest=
repo=
while (($#)); do
  case "$1" in
    --manifest) manifest=${2:-}; shift 2 ;;
    --repo) repo=${2:-}; shift 2 ;;
    *) usage ;;
  esac
done

[[ -n "$manifest" && -n "$repo" ]] || usage
[[ -f "$manifest" ]] || blocked "manifest does not exist: $manifest"
[[ -d "$repo" ]] || blocked "repository does not exist: $repo"

declare -A value seen
while IFS= read -r line || [[ -n "$line" ]]; do
  [[ -z "$line" ]] && continue
  [[ "$line" == \#* ]] && continue
  [[ "$line" == *=* ]] || blocked "malformed manifest line"
  key=${line%%=*}
  val=${line#*=}
  [[ "$key" =~ ^[a-z][a-z0-9_]*$ ]] || blocked "invalid manifest key: $key"
  [[ -z ${seen[$key]+x} ]] || blocked "duplicate manifest key: $key"
  seen[$key]=1
  value[$key]=$val
done < "$manifest"

required=(manifest_version task_id pipeline mission knowledge_decision wiki_topic wiki_source wiki_query selected_skill selected_model selected_effort graphify_decision graphify_reason graphify_evidence km03_status human_validation metrics_status metrics_context_tokens metrics_subagent_tokens km02_status g0_status g1_status g2_status g3_status g4_status g5_status)
for key in "${required[@]}"; do
  [[ -n ${value[$key]:-} ]] || blocked "required field is missing: $key"
done

[[ ${value[manifest_version]} == 1 || ${value[manifest_version]} == 2 ]] || blocked 'unsupported manifest version'
[[ ${value[pipeline]} =~ ^(discovery|audit|recovery|feature-development|bug-resolution)$ ]] || blocked 'invalid pipeline'
case ${value[knowledge_decision]} in CONSULTED|NO_MATCH|UNAVAILABLE) ;; *) blocked 'invalid knowledge decision' ;; esac
[[ ${value[wiki_topic]} == engineering || ${value[wiki_topic]} == agentic-engineering ]] || blocked "Wiki topic is not allowlisted: ${value[wiki_topic]}"
[[ ${value[wiki_source]} != /* ]] || blocked 'machine-specific Wiki paths are forbidden'
[[ ${value[wiki_source]} != *client* && ${value[wiki_source]} != *agent-memory* ]] || blocked 'client or agent-memory source is forbidden'
if [[ ${value[manifest_version]} == 1 ]]; then
  [[ ${value[selected_role]:-} != '' && ${value[selected_context]:-} != '' ]] || blocked 'selected role/context is required for manifest v1'
  [[ ${value[wiki_source]} == *.md ]] || blocked 'Wiki source must identify a Markdown article'
fi
if [[ ${value[manifest_version]} == 1 ]]; then
  [[ ${value[knowledge_transmitted]:-} != '' ]] || blocked 'knowledge_transmitted is required for manifest v1'
  [[ ${value[knowledge_used_by]:-} != '' ]] || blocked 'transmitted knowledge has no consuming agent'
fi
if [[ ${value[knowledge_decision]} == CONSULTED ]]; then
  [[ ${value[knowledge_transmitted]} != '' ]] || blocked 'consulted knowledge was not transmitted'
  if [[ ${value[manifest_version]} == 1 ]]; then
    [[ ${value[knowledge_used_by]:-} != '' ]] || blocked 'consulted knowledge has no consuming agent'
  fi
  [[ ${value[wiki_source]} == *.md ]] || blocked 'consulted Wiki source must identify a Markdown article'
  if [[ ${value[manifest_version]} == 1 ]]; then
    [[ ${value[selected_context]} == "${value[wiki_topic]}:"* ]] || blocked 'selected context is not tied to the consulted topic'
  fi
else
  [[ ${value[knowledge_reason]:-} != '' ]] || blocked 'knowledge decision requires a reason'
  [[ ${value[wiki_source]} == NONE || ${value[wiki_source]} == UNAVAILABLE ]] || blocked 'non-consulted source state is invalid'
fi

# Optional v2 routing metadata. Its absence is compatible with historical
# manifests; when present, all three fields must describe the same observation.
if [[ -n ${value[knowledge_method]:-} || -n ${value[skill_selection_proof]:-} || -n ${value[skill_selection_evidence]:-} ]]; then
  [[ ${value[manifest_version]} == 2 ]] || blocked 'routing metadata requires manifest v2'
  [[ -n ${value[knowledge_method]:-} && -n ${value[skill_selection_proof]:-} && -n ${value[skill_selection_evidence]:-} ]] || blocked 'routing metadata is incomplete'
  [[ -n ${value[adapter_instruction_load]:-} && -n ${value[adapter_instruction_evidence]:-} ]] || blocked 'routing metadata lacks adapter load evidence'
  case ${value[knowledge_method]} in wiki-query|wiki|adapter-procedure|none) ;; *) blocked 'invalid knowledge method' ;; esac
  case ${value[skill_selection_proof]} in ATTESTED|UNATTESTED|UNAVAILABLE|NOT_APPLICABLE) ;; *) blocked 'invalid skill selection proof' ;; esac
  case ${value[skill_selection_evidence]} in runtime-event|adapter-record|none) ;; *) blocked 'invalid skill selection evidence' ;; esac
  if [[ ${value[skill_selection_proof]} == ATTESTED ]]; then
    [[ ${value[skill_selection_evidence]} == runtime-event ]] || blocked 'attested skill selection lacks runtime evidence'
    [[ ${value[knowledge_method]} == wiki-query || ${value[knowledge_method]} == wiki ]] || blocked 'attested selection has no Wiki skill method'
  fi
  if [[ ${value[knowledge_method]} == adapter-procedure ]]; then
    [[ ${value[skill_selection_proof]} == UNATTESTED || ${value[skill_selection_proof]} == UNAVAILABLE ]] || blocked 'adapter procedure cannot be natively attested'
    [[ ${value[skill_selection_evidence]} == adapter-record ]] || blocked 'adapter procedure lacks adapter evidence'
  fi
  if [[ ${value[knowledge_method]} == none ]]; then
    [[ ${value[knowledge_decision]} == NO_MATCH || ${value[knowledge_decision]} == UNAVAILABLE ]] || blocked 'none method contradicts consultation result'
    [[ ${value[skill_selection_proof]} == NOT_APPLICABLE || ${value[skill_selection_proof]} == UNAVAILABLE ]] || blocked 'none method has invalid proof level'
    [[ ${value[skill_selection_evidence]} == none ]] || blocked 'none method has unexpected evidence'
  fi
  if [[ ${value[adapter_instruction_load]} == UNAVAILABLE ]]; then
    [[ ${value[adapter_instruction_evidence]} == none && ${value[knowledge_method]} == none ]] || blocked 'unavailable adapter requires none route'
  fi
fi

if [[ -n ${value[adapter_instruction_load]:-} || -n ${value[adapter_instruction_evidence]:-} ]]; then
  [[ ${value[manifest_version]} == 2 ]] || blocked 'adapter load metadata requires manifest v2'
  [[ -n ${value[adapter_instruction_load]:-} && -n ${value[adapter_instruction_evidence]:-} ]] || blocked 'adapter load metadata is incomplete'
  case ${value[adapter_instruction_load]} in LOADED|UNAVAILABLE) ;; *) blocked 'invalid adapter instruction load' ;; esac
  case ${value[adapter_instruction_evidence]} in adapter-read|none) ;; *) blocked 'invalid adapter instruction evidence' ;; esac
  if [[ ${value[adapter_instruction_load]} == LOADED ]]; then
    [[ ${value[adapter_instruction_evidence]} == adapter-read ]] || blocked 'loaded adapter lacks read evidence'
  else
    [[ ${value[adapter_instruction_evidence]} == none ]] || blocked 'unavailable adapter has unexpected evidence'
  fi
fi

if [[ ${value[manifest_version]} == 2 ]]; then
  [[ ${value[activated_roles]:-} != '' ]] || blocked 'activated_roles is required for manifest v2'
  [[ ${value[agent_receipts]:-} != '' ]] || blocked 'agent_receipts is required for manifest v2'
  [[ ${value[km02_status]} == BLOCKED ]] || blocked 'KM-02 technical status must remain BLOCKED'
  if [[ -n ${value[runtime_request]:-} ]]; then
    case "${value[runtime_request]}" in /*|../*|*/../*|*"/.." ) blocked 'runtime request path escapes repository' ;; esac
    runtime_request_path="$(realpath -m -- "$repo/${value[runtime_request]}")"
    case "$runtime_request_path" in "$repo"/*) ;; *) blocked 'runtime request path escapes repository' ;; esac
    [[ -f "$runtime_request_path" ]] || blocked 'runtime request does not exist'
    "$SCRIPT_DIR/runtime-contract.sh" validate-request "$runtime_request_path" >/dev/null || blocked 'runtime request is invalid'
    request_task="$(awk -F= '$1 == "task_id" {print $2; exit}' "$runtime_request_path")"
    request_mission="$(awk -F= '$1 == "mission" {print $2; exit}' "$runtime_request_path")"
    request_capabilities="$(awk -F= '$1 == "required_capabilities" {print $2; exit}' "$runtime_request_path")"
    [[ "$request_task" == "${value[task_id]}" && "$request_mission" == "${value[mission]}" ]] || blocked 'runtime request identity mismatch'
    # A runtime request exists only for a mission that explicitly requires its
    # capabilities. Ordinary missions omit both request and result.
    [[ -n ${value[runtime_result]:-} ]] || blocked 'explicit runtime capability request lacks a result'
    case "${value[runtime_result]}" in /*|../*|*/../*|*"/.." ) blocked 'runtime result path escapes repository' ;; esac
    runtime_result_path="$(realpath -m -- "$repo/${value[runtime_result]}")"
    case "$runtime_result_path" in "$repo"/*) ;; *) blocked 'runtime result path escapes repository' ;; esac
    [[ -f "$runtime_result_path" ]] || blocked 'runtime result does not exist'
    IFS=',' read -r -a required_capability_list <<< "$request_capabilities"
    "$SCRIPT_DIR/runtime-contract.sh" require-capabilities "$runtime_result_path" "$runtime_request_path" "${required_capability_list[@]}" >/dev/null \
      || blocked 'explicit runtime capability is not attested'
  fi
  IFS=',' read -r -a receipt_roles <<< "${value[activated_roles]}"
  declare -A receipt_seen
  has_candidate=0
  for receipt_role in "${receipt_roles[@]}"; do
    [[ -n "$receipt_role" ]] || blocked 'empty activated role'
    [[ -z "${receipt_seen[$receipt_role]+x}" ]] || blocked "duplicate activated role: $receipt_role"
    receipt=""; receipt_count=0
    IFS=',' read -r -a receipt_entries <<< "${value[agent_receipts]}"
    for entry in "${receipt_entries[@]}"; do
      if [[ "$entry" == "$receipt_role:"* ]]; then receipt="$entry"; receipt_count=$((receipt_count + 1)); fi
    done
    [[ -n "$receipt" ]] || blocked "missing knowledge receipt: $receipt_role"
    [[ $receipt_count -eq 1 ]] || blocked "duplicate knowledge receipt: $receipt_role"
    IFS=':' read -r _ receipt_proof receipt_outcome receipt_use receipt_contribution receipt_reason extra <<< "$receipt"
    [[ -n "$receipt_proof" && "$receipt_proof" != /* && "$receipt_proof" != *:* && -n "$receipt_outcome" && -n "$receipt_use" && -n "$receipt_contribution" && -n "$receipt_reason" && -z "${extra:-}" ]] || blocked "incomplete knowledge receipt: $receipt_role"
    case "$receipt_proof" in ../*|*/../*|*"/..") blocked "knowledge proof path escapes repository: $receipt_role" ;; esac
    receipt_proof_path="$(realpath -m -- "$repo/$receipt_proof")"
    case "$receipt_proof_path" in "$repo"/*) ;; *) blocked "knowledge proof path escapes repository: $receipt_role" ;; esac
    [[ -s "$receipt_proof_path" ]] || blocked "knowledge proof is missing: $receipt_role"
    grep -Fqx 'source=native-delegation' "$receipt_proof_path" || blocked "knowledge proof is not a native handoff: $receipt_role"
    grep -Fqx "role=$receipt_role" "$receipt_proof_path" || blocked "knowledge proof role mismatch: $receipt_role"
    grep -Fqx "task_id=${value[task_id]}" "$receipt_proof_path" || blocked "knowledge proof task mismatch: $receipt_role"
    grep -Fqx "pipeline=${value[pipeline]}" "$receipt_proof_path" || blocked "knowledge proof pipeline mismatch: $receipt_role"
    grep -q '^delegation_id=.' "$receipt_proof_path" || blocked "knowledge proof lacks delegation trace: $receipt_role"
    grep -Fqx 'result=PASS' "$receipt_proof_path" || blocked "knowledge proof outcome is not PASS: $receipt_role"
    case "$receipt_outcome" in RECEIVED|NO_MATCH|UNAVAILABLE) ;; *) blocked "invalid receipt outcome: $receipt_role" ;; esac
    case "$receipt_contribution" in CANDIDATE) has_candidate=1 ;; NONE_JUSTIFIED|NOT_APPLICABLE) ;; *) blocked "invalid contribution decision: $receipt_role" ;; esac
    receipt_seen[$receipt_role]=1
  done
  for entry in "${receipt_entries[@]}"; do
    role_key=${entry%%:*}
    [[ -n "${receipt_seen[$role_key]+x}" ]] || blocked "receipt role is not activated: $role_key"
  done
fi

[[ -f "$repo/${value[selected_skill]}" ]] || blocked "selected skill is missing: ${value[selected_skill]}"
if [[ ${value[manifest_version]} == 1 ]]; then
role_file="$repo/.codex/agents/${value[selected_role]}.toml"
[[ -f "$role_file" ]] || blocked "selected role profile is missing: ${value[selected_role]}"
case ",${value[knowledge_used_by]}," in
  *,${value[selected_role]},*) ;;
  *) blocked 'selected role is not recorded as a knowledge consumer' ;;
esac
grep -Fq "model = \"${value[selected_model]}\"" "$role_file" || blocked 'selected model does not match the role profile'
grep -Fq "model_reasoning_effort = \"${value[selected_effort]}\"" "$role_file" || blocked 'selected effort does not match the role profile'
fi

case ${value[graphify_decision]} in
  NOT_NEEDED)
    [[ ${value[graphify_evidence]} == none ]] || blocked 'Graphify evidence must be none when not needed'
    [[ ${value[graphify_reason]} != '' ]] || blocked 'Graphify omission lacks a reason'
    ;;
  REQUIRED)
    [[ ${value[graphify_evidence]} != none ]] || blocked 'Graphify was required but no evidence was supplied'
    evidence_path="$repo/${value[graphify_evidence]}"
    [[ -f "$evidence_path" ]] || blocked "Graphify evidence is missing: ${value[graphify_evidence]}"
    ;;
  *) blocked 'invalid Graphify decision' ;;
esac

if [[ ${value[manifest_version]} == 1 ]]; then
  [[ ${value[km03_status]} == SEALED ]] || blocked 'KM-03 candidate is not sealed after validation'
else
  if [[ $has_candidate -eq 1 ]]; then
    [[ ${value[km03_status]} == SEALED ]] || blocked 'KM-03 candidate is not sealed after validation'
  else
    [[ ${value[km03_status]} == NONE_JUSTIFIED ]] || blocked 'no-candidate mission must declare NONE_JUSTIFIED'
  fi
fi
[[ ${value[human_validation]} != PENDING ]] || blocked 'KM-03 validation is still pending'
[[ ${value[metrics_status]} == COLLECTED ]] || blocked 'available metrics were not collected'
[[ ${value[km02_status]} == BLOCKED ]] || blocked 'KM-02 must remain BLOCKED without effective isolation evidence'
[[ ${value[g0_status]} == PASS && ${value[g1_status]} == PASS ]] || blocked 'G0 and G1 must be PASS for this integration scenario'
if [[ ${value[manifest_version]} == 1 ]]; then
  [[ ${value[g5_status]} == BLOCKED:* ]] || blocked 'scenario must not imply delivery G5'
else
  case ${value[g5_status]} in READY|PASS|BLOCKED:*) ;; *) blocked 'invalid v2 G5 status' ;; esac
fi

printf 'PASS: knowledge-loop manifest task=%s pipeline=%s wiki=%s graphify=%s km03=%s km02=%s\n' \
  "${value[task_id]}" "${value[pipeline]}" "${value[wiki_topic]}" \
  "${value[graphify_decision]}" "${value[km03_status]}" "${value[km02_status]}"
