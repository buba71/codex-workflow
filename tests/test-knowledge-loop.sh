#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
CHECKER="$ROOT/scripts/knowledge-loop-check.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
expect_pass() { "$@" >/dev/null || fail "expected pass: $*"; }
expect_blocked() {
  local output
  if output="$($@ 2>&1)"; then fail "expected blocked: $*"; fi
  case "$output" in *'BLOCKED:'*) ;; *) fail "expected BLOCKED output: $output" ;; esac
}

test -x "$CHECKER" || fail 'knowledge-loop checker missing'

cat >"$TMP/nominal.tsv" <<'EOF'
manifest_version=1
task_id=sf-kf-scenario-01
pipeline=audit
mission=targeted-knowledge-integration
knowledge_decision=CONSULTED
wiki_topic=agentic-engineering
wiki_source=wiki/topics/knowledge-management-and-learning-loop.md
wiki_query=How should targeted retrieval and human-approved capture operate?
knowledge_transmitted=Retrieval is read-only, sourced, bounded, and cannot change gates or authorization.
knowledge_used_by=software-architect,qa,reviewer
selected_skill=.codex/skills/software-factory/SKILL.md
selected_role=software-architect
selected_context=agentic-engineering:knowledge-management-and-learning-loop
selected_model=gpt-5.6-terra
selected_effort=high
graphify_decision=NOT_NEEDED
graphify_reason=documentary mission has no structural impact question
graphify_evidence=none
km03_status=SEALED
human_validation=SCENARIO_APPROVED
metrics_status=COLLECTED
metrics_context_tokens=N/A:wiki source does not expose token count
metrics_subagent_tokens=N/A:no sub-agents spawned
km02_status=BLOCKED
g0_status=PASS
g1_status=PASS
g2_status=NOT_APPLICABLE:documentation-only scenario
g3_status=PASS
g4_status=PASS
g5_status=BLOCKED:no delivery or human release validation
EOF
expect_pass "$CHECKER" validate --manifest "$TMP/nominal.tsv" --repo "$ROOT"

sed 's/^wiki_topic=.*/wiki_topic=client-private/' "$TMP/nominal.tsv" >"$TMP/forbidden-topic.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/forbidden-topic.tsv" --repo "$ROOT"

sed 's/^knowledge_used_by=.*/knowledge_used_by=/' "$TMP/nominal.tsv" >"$TMP/not-used.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/not-used.tsv" --repo "$ROOT"

sed 's/^knowledge_used_by=.*/knowledge_used_by=qa,reviewer/' "$TMP/nominal.tsv" >"$TMP/role-not-used.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/role-not-used.tsv" --repo "$ROOT"

sed 's/^graphify_decision=.*/graphify_decision=REQUIRED/; s/^graphify_evidence=.*/graphify_evidence=none/' "$TMP/nominal.tsv" >"$TMP/missing-graph.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/missing-graph.tsv" --repo "$ROOT"

sed 's/^km03_status=.*/km03_status=PENDING/; s/^human_validation=.*/human_validation=PENDING/' "$TMP/nominal.tsv" >"$TMP/unvalidated-km03.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/unvalidated-km03.tsv" --repo "$ROOT"

cat >"$TMP/km02-acceptance.txt" <<'EOF'
status=APPROVED
ref=project-risk:1
version=1
scope=fictional-knowledge-mission
security_conditions=no-client-data;global-topics-only
mission=targeted-knowledge-integration
approved_by=test-reviewer
approved_at=2026-12-25
EOF
sed \
  -e 's/^manifest_version=.*/manifest_version=2/' \
  -e 's/^km03_status=.*/km03_status=NONE_JUSTIFIED/' \
  -e 's/^knowledge_decision=.*/knowledge_decision=CONSULTED/' \
  -e 's/^km02_status=.*/km02_status=BLOCKED/' \
  -e 's|^g5_status=.*|g5_status=BLOCKED:no delivery|' \
  -e '$aactivated_roles=software-architect' \
  -e '$aagent_receipts=software-architect:RECEIVED:used-context:NONE_JUSTIFIED:no-new-generalizable-lesson' \
  -e '$aknowledge_reason=targeted synthetic retrieval' \
  -e '$akm02_requirement=NOT_REQUIRED' \
  -e '$akm02_risk_acceptance=APPROVED' \
  -e '$akm02_risk_record=../../../../tmp/km02-acceptance.txt' \
  -e '$akm02_risk_acceptance_ref=project-risk:1' \
  -e '$akm02_risk_scope=fictional-knowledge-mission' \
  -e '$akm02_security_conditions=no-client-data;global-topics-only' \
  "$TMP/nominal.tsv" >"$TMP/v2.tsv"
# The checker resolves project records under --repo; install only this synthetic record in a temp repo mirror.
mkdir -p "$TMP/repo/.codex/agents" "$TMP/repo/.codex/skills"
cp -R "$ROOT/.codex/agents/." "$TMP/repo/.codex/agents/"
cp -R "$ROOT/.codex/skills/software-factory" "$TMP/repo/.codex/skills/"
cp "$TMP/km02-acceptance.txt" "$TMP/repo/risk.txt"
cat > "$TMP/repo/runtime-request.txt" <<EOF
contract_version=1
kind=request
task_id=sf-kf-scenario-01
runtime_kind=codex
role=software-architect
mission=targeted-knowledge-integration
workspace=$TMP/repo
required_capabilities=run_command
knowledge_scope=engineering
isolation_policy=none
isolation_allowed_roots=none
isolation_denied_roots=none
EOF
sed -i -e 's|^km02_risk_record=.*|km02_risk_record=risk.txt|' -e '$aruntime_request=runtime-request.txt' "$TMP/v2.tsv"
expect_pass "$CHECKER" validate --manifest "$TMP/v2.tsv" --repo "$TMP/repo"
sed 's/^g5_status=.*/g5_status=PASS/' "$TMP/v2.tsv" > "$TMP/v2-g5-pass.tsv"
expect_pass "$CHECKER" validate --manifest "$TMP/v2-g5-pass.tsv" --repo "$TMP/repo"
sed 's/^agent_receipts=.*/agent_receipts=qa:USED/' "$TMP/v2.tsv" > "$TMP/v2-missing-receipt.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-missing-receipt.tsv" --repo "$TMP/repo"
sed 's/NONE_JUSTIFIED:no-new-generalizable-lesson/NONE_JUSTIFIED:/' "$TMP/v2.tsv" > "$TMP/v2-missing-justification.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-missing-justification.tsv" --repo "$TMP/repo"
sed -e 's/NONE_JUSTIFIED:no-new-generalizable-lesson/CANDIDATE:new-lesson/' -e 's/^km03_status=.*/km03_status=NONE_JUSTIFIED/' "$TMP/v2.tsv" > "$TMP/v2-candidate-unsealed.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-candidate-unsealed.tsv" --repo "$TMP/repo"
sed -e 's/^knowledge_decision=.*/knowledge_decision=NO_MATCH/' -e 's|^wiki_source=.*|wiki_source=NONE|' -e 's/^knowledge_transmitted=.*/knowledge_transmitted=/' -e 's/^knowledge_reason=.*/knowledge_reason=no-fictional-match/' "$TMP/v2.tsv" > "$TMP/v2-no-match.tsv"
expect_pass "$CHECKER" validate --manifest "$TMP/v2-no-match.tsv" --repo "$TMP/repo"
sed -e 's/^knowledge_decision=.*/knowledge_decision=UNAVAILABLE/' -e 's|^wiki_source=.*|wiki_source=UNAVAILABLE|' -e 's/^knowledge_transmitted=.*/knowledge_transmitted=/' -e 's/^knowledge_reason=.*/knowledge_reason=wiki-unavailable/' "$TMP/v2.tsv" > "$TMP/v2-unavailable.tsv"
expect_pass "$CHECKER" validate --manifest "$TMP/v2-unavailable.tsv" --repo "$TMP/repo"
sed 's/^km02_risk_scope=.*/km02_risk_scope=changed-scope/' "$TMP/v2.tsv" > "$TMP/v2-stale-risk.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-stale-risk.tsv" --repo "$TMP/repo"
sed 's/^required_capabilities=.*/required_capabilities=run_command,filesystem_isolation/' "$TMP/repo/runtime-request.txt" > "$TMP/repo/runtime-request-isolation.txt"
sed 's|^runtime_request=.*|runtime_request=runtime-request-isolation.txt|' "$TMP/v2.tsv" > "$TMP/v2-runtime-isolation.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-runtime-isolation.tsv" --repo "$TMP/repo"

printf 'PASS: Knowledge Factory integration scenarios\n'
