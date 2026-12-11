#!/usr/bin/env bash
set -euo pipefail

usage() {
  printf 'Usage: %s validate --manifest FILE --repo ROOT\n' "$0" >&2
  exit 2
}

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

required=(manifest_version task_id pipeline mission knowledge_decision wiki_topic wiki_source wiki_query knowledge_transmitted knowledge_used_by selected_skill selected_role selected_context selected_model selected_effort graphify_decision graphify_reason graphify_evidence km03_status human_validation metrics_status metrics_context_tokens metrics_subagent_tokens km02_status g0_status g1_status g2_status g3_status g4_status g5_status)
for key in "${required[@]}"; do
  [[ -n ${value[$key]:-} ]] || blocked "required field is missing: $key"
done

[[ ${value[manifest_version]} == 1 ]] || blocked 'unsupported manifest version'
[[ ${value[pipeline]} =~ ^(discovery|audit|recovery|feature-development|bug-resolution)$ ]] || blocked 'invalid pipeline'
[[ ${value[knowledge_decision]} == CONSULTED ]] || blocked 'scenario must attest a targeted Wiki consultation'
[[ ${value[wiki_topic]} == engineering || ${value[wiki_topic]} == agentic-engineering ]] || blocked "Wiki topic is not allowlisted: ${value[wiki_topic]}"
[[ ${value[wiki_source]} != /* ]] || blocked 'machine-specific Wiki paths are forbidden'
[[ ${value[wiki_source]} != *client* && ${value[wiki_source]} != *agent-memory* ]] || blocked 'client or agent-memory source is forbidden'
[[ ${value[wiki_source]} == *.md ]] || blocked 'Wiki source must identify a Markdown article'
[[ ${value[knowledge_transmitted]} != '' ]] || blocked 'consulted knowledge was not transmitted'
[[ ${value[knowledge_used_by]} != '' ]] || blocked 'transmitted knowledge has no consuming agent'
[[ ${value[selected_context]} == "${value[wiki_topic]}:"* ]] || blocked 'selected context is not tied to the consulted topic'

role_file="$repo/.codex/agents/${value[selected_role]}.toml"
[[ -f "$role_file" ]] || blocked "selected role profile is missing: ${value[selected_role]}"
[[ -f "$repo/${value[selected_skill]}" ]] || blocked "selected skill is missing: ${value[selected_skill]}"
case ",${value[knowledge_used_by]}," in
  *,${value[selected_role]},*) ;;
  *) blocked 'selected role is not recorded as a knowledge consumer' ;;
esac
rg -Fq "model = \"${value[selected_model]}\"" "$role_file" || blocked 'selected model does not match the role profile'
rg -Fq "model_reasoning_effort = \"${value[selected_effort]}\"" "$role_file" || blocked 'selected effort does not match the role profile'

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

[[ ${value[km03_status]} == SEALED ]] || blocked 'KM-03 candidate is not sealed after validation'
[[ ${value[human_validation]} != PENDING ]] || blocked 'KM-03 validation is still pending'
[[ ${value[metrics_status]} == COLLECTED ]] || blocked 'available metrics were not collected'
[[ ${value[km02_status]} == BLOCKED ]] || blocked 'KM-02 must remain BLOCKED without effective isolation evidence'
[[ ${value[g0_status]} == PASS && ${value[g1_status]} == PASS ]] || blocked 'G0 and G1 must be PASS for this integration scenario'
[[ ${value[g5_status]} == BLOCKED:* ]] || blocked 'scenario must not imply delivery G5'

printf 'PASS: knowledge-loop manifest task=%s pipeline=%s wiki=%s graphify=%s km03=%s km02=%s\n' \
  "${value[task_id]}" "${value[pipeline]}" "${value[wiki_topic]}" \
  "${value[graphify_decision]}" "${value[km03_status]}" "${value[km02_status]}"
