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
grep -Fq 'adapters/codex/README.md' "$ROOT/.codex/skills/software-factory/SKILL.md" || fail 'Factory skill does not load the Codex adapter'
grep -Fq 'adapter_instruction_load=LOADED' "$ROOT/.codex/skills/software-factory/SKILL.md" || fail 'Factory skill does not record adapter load'
grep -Fq 'wiki-query' "$ROOT/.codex/skills/software-factory/SKILL.md" || fail 'Factory skill does not apply wiki-query routing'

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

sed \
  -e 's/^manifest_version=.*/manifest_version=2/' \
  -e 's/^km03_status=.*/km03_status=NONE_JUSTIFIED/' \
  -e 's/^knowledge_decision=.*/knowledge_decision=CONSULTED/' \
  -e 's/^km02_status=.*/km02_status=BLOCKED/' \
  -e 's|^g5_status=.*|g5_status=BLOCKED:no delivery|' \
  -e '$aactivated_roles=software-architect' \
  -e '$aagent_receipts=software-architect:proof-software-architect.txt:RECEIVED:used-context:NONE_JUSTIFIED:no-new-generalizable-lesson' \
  -e '$aknowledge_reason=targeted synthetic retrieval' \
  "$TMP/nominal.tsv" >"$TMP/v2.tsv"
mkdir -p "$TMP/repo/.codex/agents" "$TMP/repo/.codex/skills"
cp -R "$ROOT/.codex/agents/." "$TMP/repo/.codex/agents/"
cp -R "$ROOT/.codex/skills/software-factory" "$TMP/repo/.codex/skills/"
cat > "$TMP/repo/proof-software-architect.txt" <<'EOF'
source=native-delegation
role=software-architect
delegation_id=delegation-audit-architect
task_id=sf-kf-scenario-01
pipeline=audit
result=PASS
EOF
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
cat > "$TMP/repo/runtime-result.txt" <<'EOF'
contract_version=1
kind=result
task_id=sf-kf-scenario-01
runtime_kind=codex
runtime_id=execution-opaque-01
status=PASS
capabilities=run_command
capabilities_attested=run_command
isolation_status=UNAVAILABLE
isolation_evidence=none
isolation_allowed_roots=none
isolation_denied_roots=none
evidence_source=infrastructure
EOF
sed -i -e '$aruntime_request=runtime-request.txt' "$TMP/v2.tsv"
sed -i -e '$aruntime_result=runtime-result.txt' "$TMP/v2.tsv"
# An ordinary mission can omit the runtime records entirely.
sed -e '/^runtime_request=/d' -e '/^runtime_result=/d' "$TMP/v2.tsv" > "$TMP/v2-no-runtime.tsv"
expect_pass "$CHECKER" validate --manifest "$TMP/v2-no-runtime.tsv" --repo "$TMP/repo"
expect_pass "$CHECKER" validate --manifest "$TMP/v2.tsv" --repo "$TMP/repo"
sed 's/^km02_status=.*/km02_status=PASS/' "$TMP/v2.tsv" > "$TMP/v2-false-km02-pass.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-false-km02-pass.tsv" --repo "$TMP/repo"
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
sed -e '$aknowledge_method=adapter-procedure' -e '$askill_selection_proof=UNAVAILABLE' -e '$askill_selection_evidence=adapter-record' "$TMP/v2-unavailable.tsv" > "$TMP/v2-adapter-procedure.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-adapter-procedure.tsv" --repo "$TMP/repo"
sed -e '$aknowledge_method=wiki-query' -e '$askill_selection_proof=ATTESTED' -e '$askill_selection_evidence=runtime-event' -e '$aadapter_instruction_load=LOADED' -e '$aadapter_instruction_evidence=adapter-read' "$TMP/v2.tsv" > "$TMP/v2-native-route.tsv"
expect_pass "$CHECKER" validate --manifest "$TMP/v2-native-route.tsv" --repo "$TMP/repo"
sed -e '$aknowledge_method=wiki-query' -e '$askill_selection_proof=ATTESTED' -e '$askill_selection_evidence=runtime-event' "$TMP/v2.tsv" > "$TMP/v2-route-without-adapter.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-route-without-adapter.tsv" --repo "$TMP/repo"
sed -e '$aknowledge_method=wiki-query' -e '$askill_selection_proof=ATTESTED' -e '$askill_selection_evidence=none' "$TMP/v2.tsv" > "$TMP/v2-native-route-no-proof.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-native-route-no-proof.tsv" --repo "$TMP/repo"
sed -e '$aknowledge_method=adapter-procedure' -e '$askill_selection_proof=ATTESTED' -e '$askill_selection_evidence=adapter-record' "$TMP/v2.tsv" > "$TMP/v2-false-attested-procedure.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-false-attested-procedure.tsv" --repo "$TMP/repo"
sed -e '$aknowledge_method=none' -e '$askill_selection_proof=NOT_APPLICABLE' -e '$askill_selection_evidence=none' "$TMP/v2-no-match.tsv" > "$TMP/v2-none-route.tsv"
sed -i -e '$aadapter_instruction_load=UNAVAILABLE' -e '$aadapter_instruction_evidence=none' "$TMP/v2-none-route.tsv"
expect_pass "$CHECKER" validate --manifest "$TMP/v2-none-route.tsv" --repo "$TMP/repo"
sed -e '$aknowledge_method=adapter-procedure' -e '$askill_selection_proof=UNAVAILABLE' -e '$askill_selection_evidence=adapter-record' -e '$aadapter_instruction_load=LOADED' -e '$aadapter_instruction_evidence=adapter-read' "$TMP/v2.tsv" > "$TMP/v2-adapter-loaded.tsv"
expect_pass "$CHECKER" validate --manifest "$TMP/v2-adapter-loaded.tsv" --repo "$TMP/repo"
sed -e '$aadapter_instruction_load=LOADED' -e '$aadapter_instruction_evidence=none' "$TMP/v2-native-route.tsv" > "$TMP/v2-adapter-load-no-proof.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-adapter-load-no-proof.tsv" --repo "$TMP/repo"
sed -e 's/^required_capabilities=.*/required_capabilities=run_command,filesystem_isolation/' \
  -e 's|^isolation_allowed_roots=none$|isolation_allowed_roots=/engineering|' \
  -e 's|^isolation_denied_roots=none$|isolation_denied_roots=/private|' \
  "$TMP/repo/runtime-request.txt" > "$TMP/repo/runtime-request-isolation.txt"
sed 's|^runtime_request=.*|runtime_request=runtime-request-isolation.txt|' "$TMP/v2.tsv" > "$TMP/v2-runtime-isolation.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-runtime-isolation.tsv" --repo "$TMP/repo"
sed -e 's|^runtime_request=.*|runtime_request=runtime-request-isolation.txt|' -e '/^runtime_result=/d' \
  "$TMP/v2.tsv" > "$TMP/v2-runtime-result-missing.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-runtime-result-missing.tsv" --repo "$TMP/repo"
cat > "$TMP/repo/runtime-result-no-isolation.txt" <<'EOF'
contract_version=1
kind=result
task_id=sf-kf-scenario-01
runtime_kind=codex
runtime_id=execution-opaque-02
status=PASS
capabilities=run_command,filesystem_isolation
capabilities_attested=run_command
isolation_status=UNATTESTED
isolation_evidence=none
isolation_allowed_roots=none
isolation_denied_roots=none
evidence_source=infrastructure
EOF
sed -e 's|^runtime_request=.*|runtime_request=runtime-request-isolation.txt|' \
  -e 's|^runtime_result=.*|runtime_result=runtime-result-no-isolation.txt|' "$TMP/v2.tsv" > "$TMP/v2-runtime-isolation-unattested.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-runtime-isolation-unattested.tsv" --repo "$TMP/repo"
sed -e 's|^runtime_request=.*|runtime_request=runtime-request-isolation.txt|' \
  -e 's|^runtime_result=.*|runtime_result=runtime-result-no-isolation.txt|' \
  -e '$akm02_requirement=NOT_REQUIRED' "$TMP/v2.tsv" > "$TMP/v2-runtime-isolation-overridden.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-runtime-isolation-overridden.tsv" --repo "$TMP/repo"
cat > "$TMP/repo/runtime-result-isolation-pass.txt" <<'EOF'
contract_version=1
kind=result
task_id=sf-kf-scenario-01
runtime_kind=codex
runtime_id=execution-opaque-03
status=PASS
capabilities=run_command,filesystem_isolation
capabilities_attested=run_command,filesystem_isolation
isolation_status=ATTESTED
isolation_evidence=fixture-infrastructure-observation
isolation_allowed_roots=/engineering
isolation_denied_roots=/private
evidence_source=infrastructure
EOF
sed -e 's|^runtime_request=.*|runtime_request=runtime-request-isolation.txt|' \
  -e 's|^runtime_result=.*|runtime_result=runtime-result-isolation-pass.txt|' \
  "$TMP/v2.tsv" > "$TMP/v2-runtime-isolation-pass.tsv"
expect_pass "$CHECKER" validate --manifest "$TMP/v2-runtime-isolation-pass.tsv" --repo "$TMP/repo"
sed 's/^task_id=sf-kf-scenario-01$/task_id=foreign-task/' "$TMP/repo/runtime-result-isolation-pass.txt" > "$TMP/repo/runtime-result-isolation-foreign.txt"
sed 's|^runtime_result=.*|runtime_result=runtime-result-isolation-foreign.txt|' \
  "$TMP/v2-runtime-isolation-pass.tsv" > "$TMP/v2-runtime-isolation-foreign.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-runtime-isolation-foreign.tsv" --repo "$TMP/repo"
sed -e 's|^agent_receipts=.*|agent_receipts=software-architect:missing-proof.txt:RECEIVED:used-context:NONE_JUSTIFIED:no-new-generalizable-lesson|' "$TMP/v2.tsv" > "$TMP/v2-missing-proof.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-missing-proof.tsv" --repo "$TMP/repo"
sed 's/^task_id=sf-kf-scenario-01$/task_id=foreign-task/' "$TMP/repo/proof-software-architect.txt" > "$TMP/repo/proof-foreign-task.txt"
sed 's/proof-software-architect.txt/proof-foreign-task.txt/' "$TMP/v2.tsv" > "$TMP/v2-foreign-proof.tsv"
expect_blocked "$CHECKER" validate --manifest "$TMP/v2-foreign-proof.tsv" --repo "$TMP/repo"

printf 'PASS: Knowledge Factory integration scenarios\n'
