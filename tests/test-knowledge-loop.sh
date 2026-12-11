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

printf 'PASS: Knowledge Factory integration scenarios\n'
