#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GATE="$ROOT/scripts/sf-agent-gate.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
expect_pass() { "$@" >/dev/null || fail "expected pass: $*"; }
expect_blocked() {
  local output
  if output="$($@ 2>&1)"; then fail "expected blocked: $*"; fi
  case "$output" in *'BLOCKED:'*) ;; *) fail "expected BLOCKED output: $output" ;; esac
  case "$output" in *'PASS: g5'*) fail "blocked gate emitted PASS: $output" ;; esac
}
expect_blocked_reason() {
  local expected="$1"
  shift
  local output
  if output="$($@ 2>&1)"; then fail "expected blocked: $*"; fi
  case "$output" in *"$expected"*) ;; *) fail "expected '$expected', got: $output" ;; esac
  case "$output" in *'PASS: g5'*) fail "blocked gate emitted PASS: $output" ;; esac
}

git init -q "$TMP/repo"
git -C "$TMP/repo" config user.email test@example.invalid
git -C "$TMP/repo" config user.name test
git -C "$TMP/repo" remote add origin https://example.invalid/factory.git
git -C "$TMP/repo" checkout -q -b main
printf 'implementation\n' > "$TMP/repo/implementation.txt"
printf 'deliverable\n' > "$TMP/repo/deliverable.md"
git -C "$TMP/repo" add implementation.txt deliverable.md
git -C "$TMP/repo" commit -qm initial
git -C "$TMP/repo" update-ref refs/remotes/origin/main HEAD
git -C "$TMP/repo" branch --set-upstream-to=origin/main main >/dev/null

write_evidence() {
  local role="$1" runtime="$2" mission="$3"
  local path="$TMP/repo/evidence-$role.txt"
  cat > "$path" <<EOF
source=native-delegation
role=$role
runtime_id=$runtime
mission=$mission
status=COMPLETED
result=PASS
task_id=sf-test
pipeline=feature-development
EOF
  printf '%s\n' "$path"
}

planner_evidence="$(write_evidence planner runtime-planner 'plan scope')"
qa_evidence="$(write_evidence qa runtime-qa 'validate scope')"
reviewer_evidence="$(write_evidence reviewer runtime-reviewer 'review diff')"
backend_evidence="$(write_evidence backend runtime-backend 'implement scope')"

fingerprint_for_scope() {
  {
    local path
    for path in implementation.txt; do
      printf 'path=%s\n' "$path"
      printf 'head='; git -C "$TMP/repo" rev-parse "HEAD:$path" 2>/dev/null || printf 'absent\n'
      printf 'head_diff='; git -C "$TMP/repo" diff --no-ext-diff --binary HEAD -- "$path" | sha256sum | awk '{print $1}'
      if [ -e "$TMP/repo/$path" ] || [ -L "$TMP/repo/$path" ]; then
        printf 'worktree='; git -C "$TMP/repo" hash-object --no-filters -- "$path"
      else
        printf 'worktree=absent\n'
      fi
    done
  } | sha256sum | awk '{print $1}'
}

fingerprint="$(fingerprint_for_scope)"
write_manifest() {
  local reviewer_id="${1:-runtime-reviewer}" reviewer_impl="${2:-runtime-backend}" reviewer_qa="${3:-runtime-qa}" required="${4:-planner,backend,qa,reviewer}"
  local gate
  planner_evidence="$(write_evidence planner runtime-planner 'plan scope')"
  qa_evidence="$(write_evidence qa runtime-qa 'validate scope')"
  reviewer_evidence="$(write_evidence reviewer "$reviewer_id" 'review diff')"
  backend_evidence="$(write_evidence backend runtime-backend 'implement scope')"
  fingerprint="$(fingerprint_for_scope)"
  for gate in g0 g1 g2 g3 g4; do
    case "$gate" in
      g0) proof_source=orchestrator-deterministic; proof_role=orchestrator; proof_runtime=orchestrator; proof_mission=preflight ;;
      g1) proof_source=native-delegation; proof_role=planner; proof_runtime=runtime-planner; proof_mission='plan scope' ;;
      g2) proof_source=native-delegation; proof_role=backend; proof_runtime=runtime-backend; proof_mission='implement scope' ;;
      g3) proof_source=native-delegation; proof_role=qa; proof_runtime=runtime-qa; proof_mission='validate scope' ;;
      g4) proof_source=native-delegation; proof_role=reviewer; proof_runtime="$reviewer_id"; proof_mission='review diff' ;;
    esac
    cat > "$TMP/repo/gate-proof-$gate.txt" <<EOF
source=$proof_source
gate=$(printf '%s' "$gate" | tr '[:lower:]' '[:upper:]')
task_id=sf-test
pipeline=feature-development
result=PASS
role=$proof_role
runtime_id=$proof_runtime
mission=$proof_mission
subject=project
repo_root=$TMP/repo
remote=https://example.invalid/factory.git
branch=main
upstream=origin/main
remote=https://example.invalid/factory.git
workspace=$TMP/repo
EOF
    if [ "$proof_source" = native-delegation ]; then
      printf '%s\n' 'status=COMPLETED' >> "$TMP/repo/gate-proof-$gate.txt"
    fi
    if [ "$gate" = g0 ]; then printf '%s\n' 'check=sf-preflight' >> "$TMP/repo/gate-proof-$gate.txt"; fi
  done
  cat >> "$TMP/repo/gate-proof-g3.txt" <<'EOF'
transition_from=BLOCKED
transition_to=PASS
transition_reason=manifest and native QA evidence recorded after initial runtime block
EOF
  cat > "$TMP/repo/manifest.txt" <<EOF
manifest_version=1
task_id=sf-test
pipeline=feature-development
repo_root=$TMP/repo
branch=main
upstream=origin/main
remote=https://example.invalid/factory.git
workspace=$TMP/repo
required_agents_g0=$required
required_agents_g1=$required
agents_version_g0=1
agents_version_g1=1
g0_status=PASS
g1_status=PASS
g2_status=PASS
g3_status=PASS
g4_status=PASS
g5_status=READY
g4_fingerprint=$fingerprint
diff_identity=$fingerprint
g5_technical_status=READY
human_validation=PENDING
g5_final_status=PENDING
g3_initial_status=BLOCKED
g3_final_status=PASS
g3_transition_evidence=$TMP/repo/gate-proof-g3.txt
implementation_owner=$reviewer_impl
qa_owner=$reviewer_qa
reviewer_runtime_id=$reviewer_id
scope_path=implementation.txt
gate_evidence_g0=$TMP/repo/gate-proof-g0.txt
gate_evidence_g1=$TMP/repo/gate-proof-g1.txt
gate_evidence_g2=$TMP/repo/gate-proof-g2.txt
gate_evidence_g3=$TMP/repo/gate-proof-g3.txt
gate_evidence_g4=$TMP/repo/gate-proof-g4.txt
activation=planner|runtime-planner|plan scope|COMPLETED|PASS|$planner_evidence
activation=backend|runtime-backend|implement scope|COMPLETED|PASS|$backend_evidence
activation=qa|runtime-qa|validate scope|COMPLETED|PASS|$qa_evidence
activation=reviewer|$reviewer_id|review diff|COMPLETED|PASS|$reviewer_evidence
EOF
  printf 'diff_identity=%s\n' "$fingerprint" >> "$TMP/repo/gate-proof-g4.txt"
}

write_manifest

sed -i 's/^source=orchestrator-deterministic$/source=native-delegation/' "$TMP/repo/gate-proof-g0.txt"
expect_blocked_reason 'unsupported gate evidence source: g0' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt
sed -i 's/^source=native-delegation$/source=orchestrator-deterministic/' "$TMP/repo/gate-proof-g0.txt"
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

# The v2 operational schema records delegation IDs without claiming runtime
# authentication. Knowledge receipts point at the same role proof.
write_manifest
mkdir -p "$TMP/repo/.codex/skills"
cp "$ROOT/.codex/skills/software-factory/SKILL.md" "$TMP/repo/.codex/skills/software-factory.SKL"
for path in "$TMP/repo"/evidence-*.txt "$TMP/repo"/gate-proof-*.txt; do
  sed -i 's/^runtime_id=/delegation_id=/' "$path"
done
sed -i \
  -e 's/^manifest_version=1$/manifest_version=2/' \
  -e 's/^implementation_owner=/implementation_delegation_id=/' \
  -e 's/^qa_owner=/qa_delegation_id=/' \
  -e 's/^reviewer_runtime_id=/reviewer_delegation_id=/' \
  -e '$aknowledge_manifest='$TMP'/repo/knowledge-v2.txt' \
  -e '$aactivated_roles=planner,backend,qa,reviewer' \
  "$TMP/repo/manifest.txt"
printf 'knowledge_manifest=%s\n' "$TMP/repo/knowledge-v2.txt" >> "$TMP/repo/gate-proof-g0.txt"
receipt_entries=()
for role in planner backend qa reviewer; do
  case "$role" in planner) proof=evidence-planner.txt ;; backend) proof=evidence-backend.txt ;; qa) proof=evidence-qa.txt ;; reviewer) proof=evidence-reviewer.txt ;; esac
  receipt_entries+=("$role:$proof:RECEIVED:used-context:NONE_JUSTIFIED:no-new-generalizable-knowledge")
done
receipt_list="$(IFS=,; printf '%s' "${receipt_entries[*]}")"
cat > "$TMP/repo/knowledge-v2.txt" <<EOF
manifest_version=2
task_id=sf-test
pipeline=feature-development
mission=feature-test
knowledge_decision=CONSULTED
wiki_topic=engineering
wiki_source=wiki/topics/test-engineering.md
wiki_query=validation contract
knowledge_transmitted=sourced fixture context
knowledge_used_by=planner,backend,qa,reviewer
selected_skill=.codex/skills/software-factory.SKL
selected_model=test-model
selected_effort=medium
graphify_decision=NOT_NEEDED
graphify_reason=fixture has no code graph question
graphify_evidence=none
km03_status=NONE_JUSTIFIED
human_validation=NOT_REQUIRED
metrics_status=COLLECTED
metrics_context_tokens=N/A:test fixture
metrics_subagent_tokens=N/A:test fixture
km02_status=BLOCKED
g0_status=PASS
g1_status=PASS
g2_status=PASS
g3_status=PASS
g4_status=PASS
g5_status=READY
activated_roles=planner,backend,qa,reviewer
agent_receipts=$receipt_list
EOF
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt
for gate in G0 G1 G2 G3 G4; do
  expect_pass "$GATE" verify-gate --manifest "$TMP/repo/manifest.txt" --repo "$TMP/repo" --gate "$gate" --scope-path implementation.txt
done
cp "$TMP/repo/gate-proof-g2.txt" "$TMP/repo/gate-proof-g2.bad.txt"
sed -i 's/^task_id=sf-test$/task_id=foreign-task/' "$TMP/repo/gate-proof-g2.bad.txt"
sed -i 's|^gate_evidence_g2=.*|gate_evidence_g2='$TMP'/repo/gate-proof-g2.bad.txt|' "$TMP/repo/manifest.txt"
expect_blocked_reason 'gate proof task mismatch' "$GATE" verify-gate --manifest "$TMP/repo/manifest.txt" --repo "$TMP/repo" --gate G2
sed -i 's|^gate_evidence_g2=.*|gate_evidence_g2='$TMP'/repo/gate-proof-g2.txt|' "$TMP/repo/manifest.txt"
sed -i 's/^g4_fingerprint=.*/g4_fingerprint=stale-fingerprint/' "$TMP/repo/manifest.txt"
expect_blocked "$GATE" verify-gate --manifest "$TMP/repo/manifest.txt" --repo "$TMP/repo" --gate G4 --scope-path implementation.txt
sed -i "s/^g4_fingerprint=.*/g4_fingerprint=$fingerprint/" "$TMP/repo/manifest.txt"

write_manifest
sed -i -e 's/^required_agents_g0=planner,backend,qa,reviewer$/required_agents_g0=backend,qa,reviewer/' \
  -e 's/^required_agents_g1=planner,backend,qa,reviewer$/required_agents_g1=backend,qa,reviewer/' \
  -e '/^activation=planner/d' "$TMP/repo/manifest.txt"
sed -i -e 's/^source=native-delegation$/source=orchestrator-deterministic/' \
  -e 's/^role=planner$/role=orchestrator/' \
  -e 's/^runtime_id=runtime-planner$/runtime_id=orchestrator/' \
  -e 's/^mission=plan scope$/mission=simple mini-plan/' "$TMP/repo/gate-proof-g1.txt"
printf 'simple_mini_plan=YES\n' >> "$TMP/repo/gate-proof-g1.txt"
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
sed -i -e 's/^required_agents_g0=planner,backend,qa,reviewer$/required_agents_g0=backend,qa,reviewer/' \
  -e 's/^required_agents_g1=planner,backend,qa,reviewer$/required_agents_g1=backend,qa,reviewer/' \
  -e '/^activation=planner/d' "$TMP/repo/manifest.txt"
sed -i -e 's/^source=native-delegation$/source=orchestrator-deterministic/' \
  -e 's/^role=planner$/role=orchestrator/' \
  -e 's/^runtime_id=runtime-planner$/runtime_id=orchestrator/' \
  -e 's/^mission=plan scope$/mission=simple mini-plan/' "$TMP/repo/gate-proof-g1.txt"
expect_blocked_reason 'G1 orchestrator evidence lacks simple mini-plan marker' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
sed -i 's/^runtime_id=runtime-backend$/runtime_id=foreign-runtime/' "$TMP/repo/gate-proof-g2.txt"
expect_blocked_reason 'G2 evidence does not match implementation owner' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
sed -i 's/^mission=implement scope$/mission=other mission/' "$TMP/repo/gate-proof-g2.txt"
expect_blocked_reason 'G2 evidence mission does not match implementer activation' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
sed -i 's/^source=native-delegation$/source=orchestrator-deterministic/' "$TMP/repo/gate-proof-g2.txt"
expect_blocked_reason 'unsupported gate evidence source: g2' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

prepare_audit_not_applicable() {
  local path architect_evidence
  write_manifest
  architect_evidence="$(write_evidence software-architect runtime-architect 'audit architecture')"
  for path in "$TMP/repo"/evidence-*.txt "$TMP/repo"/gate-proof-*.txt; do
    sed -i 's/^pipeline=feature-development$/pipeline=audit/' "$path"
  done
  sed -i \
    -e 's/^pipeline=feature-development$/pipeline=audit/' \
    -e 's/^g2_status=PASS$/g2_status=NOT_APPLICABLE/' \
    "$TMP/repo/manifest.txt"
  printf '%s\n' 'g2_reason=no-implementation-in-scope' >> "$TMP/repo/manifest.txt"
  printf '%s\n' 'planned_g2_status=NOT_APPLICABLE' 'planned_g2_reason=no-implementation-in-scope' >> "$TMP/repo/gate-proof-g1.txt"
  sed -i -e 's/^source=native-delegation$/source=orchestrator-deterministic/' \
    -e 's/^result=PASS$/result=NOT_APPLICABLE/' \
    -e 's/^role=backend$/role=orchestrator/' \
    -e 's/^runtime_id=runtime-backend$/runtime_id=orchestrator/' \
    -e 's/^mission=implement scope$/mission=audit-no-implementation/' "$TMP/repo/gate-proof-g2.txt"
  printf '%s\n' 'reason=no-implementation-in-scope' 'scope_change=NONE' >> "$TMP/repo/gate-proof-g2.txt"
  sed -i -e 's/^required_agents_g0=.*/required_agents_g0=software-architect,qa,reviewer/' \
    -e 's/^required_agents_g1=.*/required_agents_g1=software-architect,qa,reviewer/' \
    -e 's/^implementation_owner=.*/implementation_owner=NONE/' \
    -e '/^activation=planner/d' \
    -e '/^activation=backend/d' "$TMP/repo/manifest.txt"
  printf 'activation=software-architect|runtime-architect|audit architecture|COMPLETED|PASS|%s\n' "$architect_evidence" >> "$TMP/repo/manifest.txt"
  sed -i -e 's/^role=planner$/role=software-architect/' \
    -e 's/^runtime_id=runtime-planner$/runtime_id=runtime-architect/' \
    -e 's/^mission=plan scope$/mission=audit architecture/' "$TMP/repo/gate-proof-g1.txt"
}

prepare_audit_not_applicable
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

prepare_audit_not_applicable
sed -i 's/^g3_status=PASS$/g3_status=NOT_APPLICABLE/' "$TMP/repo/manifest.txt"
printf 'g3_reason=qa-is-required-for-audit\n' >> "$TMP/repo/manifest.txt"
expect_blocked_reason 'g3 NOT_APPLICABLE is not allowed for pipeline audit' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

prepare_pipeline_not_applicable() {
  local pipeline="$1"
  write_manifest
  sed -i "s/^pipeline=feature-development$/pipeline=$pipeline/" "$TMP/repo"/evidence-*.txt "$TMP/repo"/gate-proof-*.txt "$TMP/repo/manifest.txt"
  sed -i -e 's/^g2_status=PASS$/g2_status=NOT_APPLICABLE/' \
    -e 's/^g3_status=PASS$/g3_status=NOT_APPLICABLE/' \
    -e 's/^g4_status=PASS$/g4_status=NOT_APPLICABLE/' \
    "$TMP/repo/manifest.txt"
  sed -i -e 's/^result=PASS$/result=NOT_APPLICABLE/' \
    "$TMP/repo/gate-proof-g2.txt" "$TMP/repo/gate-proof-g3.txt" "$TMP/repo/gate-proof-g4.txt"
  printf '%s\n' 'g2_reason=no-implementation-in-scope' 'g3_reason=no-qa-required' 'g4_reason=no-independent-review-required' >> "$TMP/repo/manifest.txt"
  printf '%s\n' \
    'planned_g2_status=NOT_APPLICABLE' 'planned_g2_reason=no-implementation-in-scope' \
    'planned_g3_status=NOT_APPLICABLE' 'planned_g3_reason=no-qa-required' \
    'planned_g4_status=NOT_APPLICABLE' 'planned_g4_reason=no-independent-review-required' >> "$TMP/repo/gate-proof-g1.txt"
  printf '%s\n' 'reason=no-implementation-in-scope' 'scope_change=NONE' >> "$TMP/repo/gate-proof-g2.txt"
  printf '%s\n' 'reason=no-qa-required' 'scope_change=NONE' >> "$TMP/repo/gate-proof-g3.txt"
  printf '%s\n' 'reason=no-independent-review-required' 'scope_change=NONE' >> "$TMP/repo/gate-proof-g4.txt"
  for path in "$TMP/repo/gate-proof-g2.txt" "$TMP/repo/gate-proof-g3.txt" "$TMP/repo/gate-proof-g4.txt"; do
    sed -i -e 's/^source=native-delegation$/source=orchestrator-deterministic/' \
      -e 's/^role=backend$/role=orchestrator/' \
      -e 's/^role=qa$/role=orchestrator/' \
      -e 's/^role=reviewer$/role=orchestrator/' \
      -e 's/^runtime_id=runtime-backend$/runtime_id=orchestrator/' \
      -e 's/^runtime_id=runtime-qa$/runtime_id=orchestrator/' \
      -e 's/^runtime_id=runtime-reviewer$/runtime_id=orchestrator/' \
      -e 's/^mission=implement scope$/mission=not-applicable-by-contract/' \
      -e 's/^mission=validate scope$/mission=not-applicable-by-contract/' \
      -e 's/^mission=review diff$/mission=not-applicable-by-contract/' "$path"
  done
  if [ "$pipeline" = discovery ]; then
    local product_evidence
    product_evidence="$(write_evidence product-analyst runtime-product 'discovery scope')"
    sed -i 's/^pipeline=feature-development$/pipeline=discovery/' "$product_evidence"
    sed -i -e 's/^required_agents_g0=.*/required_agents_g0=product-analyst,planner/' \
      -e 's/^required_agents_g1=.*/required_agents_g1=product-analyst,planner/' \
      -e 's/^implementation_owner=.*/implementation_owner=NONE/' \
      -e 's/^qa_owner=.*/qa_owner=NONE/' \
      -e 's/^reviewer_runtime_id=.*/reviewer_runtime_id=NONE/' \
      -e '/^activation=backend/d' -e '/^activation=qa/d' -e '/^activation=reviewer/d' \
      -e 's/^g3_initial_status=BLOCKED$/g3_initial_status=NOT_APPLICABLE/' \
      -e 's/^g3_final_status=PASS$/g3_final_status=NOT_APPLICABLE/' \
      "$TMP/repo/manifest.txt"
    printf 'activation=product-analyst|runtime-product|discovery scope|COMPLETED|PASS|%s\n' "$product_evidence" >> "$TMP/repo/manifest.txt"
  fi
}

prepare_pipeline_not_applicable discovery
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
sed -i 's/^pipeline=feature-development$/pipeline=recovery/' "$TMP/repo"/evidence-*.txt "$TMP/repo"/gate-proof-*.txt "$TMP/repo/manifest.txt"
architect_evidence="$(write_evidence software-architect runtime-architect 'recovery diagnostic')"
sed -i 's/^pipeline=feature-development$/pipeline=recovery/' "$architect_evidence"
sed -i 's/^g2_status=PASS$/g2_status=NOT_APPLICABLE/' "$TMP/repo/manifest.txt"
sed -i -e 's/^source=native-delegation$/source=orchestrator-deterministic/' \
  -e 's/^result=PASS$/result=NOT_APPLICABLE/' \
  -e 's/^role=backend$/role=orchestrator/' \
  -e 's/^runtime_id=runtime-backend$/runtime_id=orchestrator/' \
  -e 's/^mission=implement scope$/mission=diagnostic-only-recovery/' "$TMP/repo/gate-proof-g2.txt"
printf '%s\n' 'g2_reason=diagnostic-only-recovery' >> "$TMP/repo/manifest.txt"
printf '%s\n' 'planned_g2_status=NOT_APPLICABLE' 'planned_g2_reason=diagnostic-only-recovery' >> "$TMP/repo/gate-proof-g1.txt"
printf '%s\n' 'reason=diagnostic-only-recovery' 'scope_change=NONE' >> "$TMP/repo/gate-proof-g2.txt"
sed -i -e 's/^required_agents_g0=.*/required_agents_g0=software-architect,planner,qa,reviewer/' \
  -e 's/^required_agents_g1=.*/required_agents_g1=software-architect,planner,qa,reviewer/' \
  -e 's/^implementation_owner=.*/implementation_owner=NONE/' \
  -e '/^activation=backend/d' "$TMP/repo/manifest.txt"
printf 'activation=software-architect|runtime-architect|recovery diagnostic|COMPLETED|PASS|%s\n' "$architect_evidence" >> "$TMP/repo/manifest.txt"
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
sed -i 's/^pipeline=feature-development$/pipeline=recovery/' "$TMP/repo"/evidence-*.txt "$TMP/repo"/gate-proof-*.txt "$TMP/repo/manifest.txt"
architect_evidence="$(write_evidence software-architect runtime-architect 'recovery architecture')"
sed -i 's/^pipeline=feature-development$/pipeline=recovery/' "$architect_evidence"
sed -i -e 's/^required_agents_g0=.*/required_agents_g0=software-architect,planner,backend,qa,reviewer/' \
  -e 's/^required_agents_g1=.*/required_agents_g1=software-architect,planner,backend,qa,reviewer/' "$TMP/repo/manifest.txt"
printf 'activation=software-architect|runtime-architect|recovery architecture|COMPLETED|PASS|%s\n' "$architect_evidence" >> "$TMP/repo/manifest.txt"
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest '' '' '' 'planner,backend,qa'
sed -i 's/^pipeline=feature-development$/pipeline=bug-resolution/' "$TMP/repo"/evidence-*.txt "$TMP/repo"/gate-proof-*.txt "$TMP/repo/manifest.txt"
sed -i -e 's/^g4_status=PASS$/g4_status=NOT_APPLICABLE/' "$TMP/repo/manifest.txt" \
  -e 's/^result=PASS$/result=NOT_APPLICABLE/' "$TMP/repo/gate-proof-g4.txt"
sed -i '/^activation=reviewer/d' "$TMP/repo/manifest.txt"
sed -i 's/^reviewer_runtime_id=.*/reviewer_runtime_id=NONE/' "$TMP/repo/manifest.txt"
sed -i -e 's/^source=native-delegation$/source=orchestrator-deterministic/' \
  -e 's/^role=reviewer$/role=orchestrator/' \
  -e 's/^runtime_id=runtime-reviewer$/runtime_id=orchestrator/' \
  -e 's/^mission=review diff$/mission=low-risk-no-independent-review/' "$TMP/repo/gate-proof-g4.txt"
printf '%s\n' 'g4_reason=low-risk-no-independent-review' >> "$TMP/repo/manifest.txt"
printf '%s\n' 'reason=low-risk-no-independent-review' 'scope_change=NONE' >> "$TMP/repo/gate-proof-g4.txt"
printf '%s\n' 'planned_g4_status=NOT_APPLICABLE' 'planned_g4_reason=low-risk-no-independent-review' >> "$TMP/repo/gate-proof-g1.txt"
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

prepare_audit_not_applicable
printf '%s\n' 'out-of-contract implementation change' >> "$TMP/repo/implementation.txt"
expect_blocked_reason 'G2 NOT_APPLICABLE requires no in-scope implementation change' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt
git -C "$TMP/repo" checkout -q -- implementation.txt

prepare_audit_not_applicable
for path in "$TMP/repo"/evidence-*.txt "$TMP/repo"/gate-proof-*.txt; do
  sed -i 's/^pipeline=audit$/pipeline=feature-development/' "$path"
done
sed -i 's/^pipeline=audit$/pipeline=feature-development/' "$TMP/repo/manifest.txt"
expect_blocked_reason 'G2 NOT_APPLICABLE is only allowed for the audit pipeline' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

prepare_audit_not_applicable
sed -i '/^g2_reason=/d' "$TMP/repo/manifest.txt"
expect_blocked_reason 'G2 NOT_APPLICABLE requires a justification' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

prepare_audit_not_applicable
sed -i 's/^result=NOT_APPLICABLE$/result=PASS/' "$TMP/repo/gate-proof-g2.txt"
expect_blocked_reason 'G2 NOT_APPLICABLE evidence result is not matching' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

prepare_audit_not_applicable
sed -i 's/^reason=no-implementation-in-scope$/reason=wrong-justification/' "$TMP/repo/gate-proof-g2.txt"
expect_blocked_reason 'G2 NOT_APPLICABLE evidence justification is not matching' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

prepare_audit_not_applicable
sed -i '/^planned_g2_status=/d' "$TMP/repo/gate-proof-g1.txt"
expect_blocked_reason 'g2 NOT_APPLICABLE was not planned at G1' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
sed -e 's/^manifest_version=1$/manifest_version=2/' \
  -e 's/^implementation_owner=/implementation_delegation_id=/' \
  -e 's/^qa_owner=/qa_delegation_id=/' \
  -e 's/^reviewer_runtime_id=/reviewer_delegation_id=/' \
  "$TMP/repo/manifest.txt" > "$TMP/repo/manifest.v2-missing-knowledge.txt"
for path in "$TMP/repo"/evidence-*.txt "$TMP/repo"/gate-proof-*.txt; do
  sed -i 's/^runtime_id=/delegation_id=/' "$path"
done
expect_blocked_reason 'manifest v2 requires a Knowledge Loop manifest' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.v2-missing-knowledge.txt" --deliverable deliverable.md --scope-path implementation.txt
write_manifest

sed 's/^activation=reviewer|\([^|]*\)|review diff|COMPLETED|PASS|/activation=reviewer|\1|review diff|PENDING|NOT_RUN|/' "$TMP/repo/manifest.txt" > "$TMP/repo/manifest.reviewer-pending.txt"
expect_blocked_reason 'agent execution is not completed: reviewer' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.reviewer-pending.txt" --deliverable deliverable.md --scope-path implementation.txt

printf 'pre-existing out of scope\n' > "$TMP/repo/out-of-scope.txt"
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt
case "$(cat "$TMP/repo/out-of-scope.txt")" in 'pre-existing out of scope') ;; *) fail 'out-of-scope file was modified' ;; esac
rm "$TMP/repo/out-of-scope.txt"

sed 's/^scope_path=implementation.txt$/scope_path=..\/implementation.txt/' "$TMP/repo/manifest.txt" > "$TMP/repo/manifest.parent-scope.txt"
expect_blocked_reason 'scope path must remain within repository root' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.parent-scope.txt" --deliverable deliverable.md --scope-path ../implementation.txt

printf 'outside\n' > "$TMP/outside.txt"
ln -s "$TMP/outside.txt" "$TMP/repo/outside-link.txt"
sed 's/^scope_path=implementation.txt$/scope_path=outside-link.txt/' "$TMP/repo/manifest.txt" > "$TMP/repo/manifest.outside-scope.txt"
expect_blocked_reason 'scope path must remain within repository root' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.outside-scope.txt" --deliverable deliverable.md --scope-path outside-link.txt

sed 's/^branch=main$/branch=other/' "$TMP/repo/manifest.txt" > "$TMP/repo/manifest.identity-mismatch.txt"
expect_blocked "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.identity-mismatch.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest runtime-reviewer runtime-implementer runtime-qa 'planner,planner,backend,qa,reviewer'
expect_blocked_reason 'duplicate G0 required role: planner' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest runtime-reviewer runtime-implementer runtime-qa 'planner,backend,qa'
expect_blocked_reason 'Reviewer is not in the G1 required agent list' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
printf 'staged change\n' >> "$TMP/repo/implementation.txt"
git -C "$TMP/repo" add implementation.txt
expect_blocked "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt
git -C "$TMP/repo" reset -q HEAD -- implementation.txt
git -C "$TMP/repo" checkout -q -- implementation.txt

printf 'same content after snapshot\n' >> "$TMP/repo/implementation.txt"
write_manifest
git -C "$TMP/repo" add implementation.txt
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt
git -C "$TMP/repo" reset -q HEAD -- implementation.txt
git -C "$TMP/repo" checkout -q -- implementation.txt

cp "$TMP/repo/manifest.txt" "$TMP/repo/manifest.missing-agent.txt"
sed -i '/activation=reviewer/d' "$TMP/repo/manifest.missing-agent.txt"
expect_blocked "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.missing-agent.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest orchestrator
expect_blocked_reason 'orchestrator cannot substitute for agent: reviewer' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest runtime-reviewer runtime-reviewer
expect_blocked_reason 'Reviewer participated in implementation' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
printf 'post-review change\n' >> "$TMP/repo/implementation.txt"
expect_blocked "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

git -C "$TMP/repo" checkout -q -- implementation.txt
write_manifest
rm "$TMP/repo/evidence-reviewer.txt"
expect_blocked "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
rm "$TMP/repo/gate-proof-g0.txt"
expect_blocked "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
sed -i 's/^gate=G4$/gate=G3/' "$TMP/repo/gate-proof-g4.txt"
expect_blocked_reason 'gate evidence is misbound: g4' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
sed -i 's/^diff_identity=.*/diff_identity=stale-fingerprint/' "$TMP/repo/gate-proof-g4.txt"
expect_blocked_reason 'G4 evidence diff fingerprint mismatch' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
sed -i 's/^task_id=sf-test$/task_id=other-task/' "$TMP/repo/evidence-backend.txt"
expect_blocked_reason 'native evidence task mismatch: backend' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
sed -i '/^transition_reason=/d' "$TMP/repo/gate-proof-g3.txt"
expect_blocked_reason 'G3 transition reason is missing' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

write_manifest
sed -i 's/^required_agents_g0=planner,backend,qa,reviewer$/required_agents_g0=planner,backend,qa,reviewer/' "$TMP/repo/manifest.txt"
sed -i 's/^required_agents_g1=planner,backend,qa,reviewer$/required_agents_g1=planner,qa,reviewer/' "$TMP/repo/manifest.txt"
sed -i 's/^agents_version_g1=1$/agents_version_g1=2/' "$TMP/repo/manifest.txt"
printf '%s\n' 'agent_change=remove|backend|obsolete|requalified|PENDING' >> "$TMP/repo/manifest.txt"
expect_blocked_reason 'required role removal lacks human approval' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

# v1.2 operational-root boundary: mission evidence is local to the configured
# root, while the technical scope remains outside it. Historical manifests keep
# their v1 behavior when no operational root is supplied.
write_manifest
mkdir -p "$TMP/repo/.software-factory/missions/sf-test"
printf '/.software-factory/\n' > "$TMP/repo/.gitignore"
for path in "$TMP/repo"/evidence-*.txt "$TMP/repo"/gate-proof-*.txt; do
  cp "$path" "$TMP/repo/.software-factory/missions/sf-test/$(basename "$path")"
done
sed -i 's/^runtime_id=/delegation_id=/' "$TMP/repo/.software-factory/missions/sf-test"/evidence-*.txt "$TMP/repo/.software-factory/missions/sf-test"/gate-proof-*.txt
cp "$TMP/repo/knowledge-v2.txt" "$TMP/repo/.software-factory/missions/sf-test/knowledge-v2.txt"
sed -i 's|:\(evidence-[^:]*\.txt\):|:.software-factory/missions/sf-test/\1:|g' "$TMP/repo/.software-factory/missions/sf-test/knowledge-v2.txt"
printf 'knowledge_manifest=%s\n' "$TMP/repo/.software-factory/missions/sf-test/knowledge-v2.txt" >> "$TMP/repo/.software-factory/missions/sf-test/gate-proof-g0.txt"
sed \
  -e 's/^manifest_version=1$/manifest_version=2/' \
  -e 's/^implementation_owner=/implementation_delegation_id=/' \
  -e 's/^qa_owner=/qa_delegation_id=/' \
  -e 's/^reviewer_runtime_id=/reviewer_delegation_id=/' \
  -e 's/^runtime_id=/delegation_id=/' \
  -e 's|^g3_transition_evidence=.*|g3_transition_evidence='$TMP'/repo/.software-factory/missions/sf-test/gate-proof-g3.txt|' \
  -e 's|^gate_evidence_g\([0-4]\)=.*|gate_evidence_g\1='$TMP'/repo/.software-factory/missions/sf-test/gate-proof-g\1.txt|' \
  -e 's|\(/evidence-[^|]*\.txt\)|/\.software-factory/missions/sf-test\1|' \
  -e 's|^activation=\([^|]*\)|activation=\1|' \
  -e '$aknowledge_manifest='$TMP'/repo/.software-factory/missions/sf-test/knowledge-v2.txt' \
  -e '$aoperations_root=.software-factory/missions/sf-test' \
  "$TMP/repo/manifest.txt" > "$TMP/repo/.software-factory/missions/sf-test/manifest.txt"
sed -i \
  -e 's/^delegation_id=/delegation_id=/' \
  -e 's|^knowledge_manifest=.*|knowledge_manifest='$TMP'/repo/.software-factory/missions/sf-test/knowledge-v2.txt|' \
  "$TMP/repo/.software-factory/missions/sf-test/manifest.txt"
sed -i 's|^knowledge_manifest=.*|knowledge_manifest='"$TMP"'/repo/.software-factory/missions/sf-test/knowledge-v2.txt|' \
  "$TMP/repo/.software-factory/missions/sf-test/manifest.txt"
sed -i "s|$TMP/repo/evidence-|$TMP/repo/.software-factory/missions/sf-test/evidence-|g" \
  "$TMP/repo/.software-factory/missions/sf-test/manifest.txt"
GATE_BASELINE="$TMP/repo/.software-factory/missions/sf-test/status-baseline.txt"
"$GATE" status-baseline --repo "$TMP/repo" --operations-root .software-factory/missions/sf-test > "$GATE_BASELINE"
printf 'status_baseline=%s\n' "$GATE_BASELINE" >> "$TMP/repo/.software-factory/missions/sf-test/gate-proof-g0.txt"
printf 'status_baseline_sha256=%s\n' "$(sha256sum "$GATE_BASELINE" | awk '{print $1}')" >> "$TMP/repo/.software-factory/missions/sf-test/gate-proof-g0.txt"
non_scope_digest="$({
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    case "$path" in implementation.txt|.software-factory/missions/sf-test/*) continue ;; esac
    index_hash="$(git -C "$TMP/repo" rev-parse ":$path" 2>/dev/null || printf absent)"
    worktree_hash="$(git -C "$TMP/repo" hash-object --no-filters -- "$path" 2>/dev/null || printf absent)"
    printf 'tracked|%s|index=%s|worktree=%s\n' "$path" "$index_hash" "$worktree_hash"
  done < <(git -C "$TMP/repo" diff --name-only HEAD)
  while IFS= read -r path; do
    [ -n "$path" ] || continue
    case "$path" in implementation.txt|.software-factory/missions/sf-test/*) continue ;; esac
    worktree_hash="$(git -C "$TMP/repo" hash-object --no-filters -- "$path" 2>/dev/null || printf absent)"
    printf 'untracked|%s|index=absent|worktree=%s\n' "$path" "$worktree_hash"
  done < <(git -C "$TMP/repo" ls-files --others --exclude-standard)
} | LC_ALL=C sort | sha256sum | awk '{print $1}')"
printf 'non_scope_status_digest=%s\n' "$non_scope_digest" >> "$TMP/repo/.software-factory/missions/sf-test/gate-proof-g0.txt"
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent \
  --manifest "$TMP/repo/.software-factory/missions/sf-test/manifest.txt" --operations-root .software-factory/missions/sf-test \
  --deliverable deliverable.md --scope-path implementation.txt
printf 'local operational record\n' > "$TMP/repo/.software-factory/missions/sf-test/local-record.txt"
expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent \
  --manifest "$TMP/repo/.software-factory/missions/sf-test/manifest.txt" --operations-root .software-factory/missions/sf-test \
  --deliverable deliverable.md --scope-path implementation.txt

# Relative manifest/evidence paths are anchored at the repository, not the caller's CWD.
relative_root=.software-factory/missions/sf-test-relative
cp -R "$TMP/repo/.software-factory/missions/sf-test" "$TMP/repo/$relative_root"
for path in "$TMP/repo/$relative_root"/*; do
  sed -i "s|$TMP/repo/.software-factory/missions/sf-test/|$relative_root/|g" "$path"
done
sed -i "s|^knowledge_manifest=.*|knowledge_manifest=$TMP/repo/$relative_root/knowledge-v2.txt|" "$TMP/repo/$relative_root/gate-proof-g0.txt"
sed -i "s|^operations_root=.*|operations_root=$relative_root|" "$TMP/repo/$relative_root/manifest.txt"
(
  cd "$TMP"
  expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent \
    --manifest "$relative_root/manifest.txt" --operations-root "$relative_root" \
    --deliverable deliverable.md --scope-path implementation.txt
)

printf '%s\n' 'out-of-scope mutation' > "$TMP/repo/out-of-scope.txt"
expect_blocked_reason 'non-scope status changed since G0' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent \
  --manifest "$TMP/repo/.software-factory/missions/sf-test/manifest.txt" --operations-root .software-factory/missions/sf-test \
  --deliverable deliverable.md --scope-path implementation.txt
printf '%s\n' 'tracked out-of-scope mutation' > "$TMP/repo/out-of-scope-tracked.txt"
git -C "$TMP/repo" add out-of-scope-tracked.txt
expect_blocked_reason 'non-scope status changed since G0' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent \
  --manifest "$TMP/repo/.software-factory/missions/sf-test/manifest.txt" --operations-root .software-factory/missions/sf-test \
  --deliverable deliverable.md --scope-path implementation.txt

# Invalid operational roots and evidence outside the boundary fail closed.
expect_blocked_reason 'operations root must be repository-relative' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent \
  --manifest "$TMP/repo/.software-factory/missions/sf-test/manifest.txt" --operations-root /tmp/ops --deliverable deliverable.md --scope-path implementation.txt
expect_blocked_reason 'operations root must remain within repository root' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent \
  --manifest "$TMP/repo/.software-factory/missions/sf-test/manifest.txt" --operations-root ../ops --deliverable deliverable.md --scope-path implementation.txt
ln -s "$TMP" "$TMP/repo/ops-link"
expect_blocked_reason 'operations root must remain within repository root' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent \
  --manifest "$TMP/repo/.software-factory/missions/sf-test/manifest.txt" --operations-root ops-link --deliverable deliverable.md --scope-path implementation.txt
cp "$TMP/repo/.software-factory/missions/sf-test/manifest.txt" "$TMP/repo/.software-factory/missions/sf-test/manifest.ops-outside.txt"
sed -i 's|^gate_evidence_g4=.*|gate_evidence_g4='$TMP'/repo/gate-proof-g4.txt|' "$TMP/repo/.software-factory/missions/sf-test/manifest.ops-outside.txt"
expect_blocked_reason 'mission evidence must reside under operations root' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent \
  --manifest "$TMP/repo/.software-factory/missions/sf-test/manifest.ops-outside.txt" --operations-root .software-factory/missions/sf-test --deliverable deliverable.md --scope-path implementation.txt

# A clean project has a valid empty baseline.
git init -q "$TMP/clean-repo"
git -C "$TMP/clean-repo" config user.email test@example.invalid
git -C "$TMP/clean-repo" config user.name test
printf '/.software-factory/\n' > "$TMP/clean-repo/.gitignore"
printf 'base\n' > "$TMP/clean-repo/base.txt"
git -C "$TMP/clean-repo" add .gitignore base.txt
git -C "$TMP/clean-repo" commit -qm initial
"$GATE" status-baseline --repo "$TMP/clean-repo" --operations-root .software-factory > "$TMP/empty-baseline.txt"
[ ! -s "$TMP/empty-baseline.txt" ] || fail 'clean status baseline must be empty'

printf 'PASS: SF-01/SF-02 red scenarios are wired\n'
