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
  local reviewer_id="${1:-runtime-reviewer}" reviewer_impl="${2:-runtime-implementer}" reviewer_qa="${3:-runtime-qa}" required="${4:-planner,backend,qa,reviewer}"
  local gate
  planner_evidence="$(write_evidence planner runtime-planner 'plan scope')"
  qa_evidence="$(write_evidence qa runtime-qa 'validate scope')"
  reviewer_evidence="$(write_evidence reviewer "$reviewer_id" 'review diff')"
  backend_evidence="$(write_evidence backend runtime-backend 'implement scope')"
  fingerprint="$(fingerprint_for_scope)"
  for gate in g0 g1 g2 g3 g4; do
    cat > "$TMP/repo/gate-proof-$gate.txt" <<EOF
source=native-delegation
gate=$(printf '%s' "$gate" | tr '[:lower:]' '[:upper:]')
task_id=sf-test
pipeline=feature-development
result=PASS
subject=project
repo_root=$TMP/repo
remote=https://example.invalid/factory.git
branch=main
upstream=origin/main
workspace=$TMP/repo
EOF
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

expect_pass "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.txt" --deliverable deliverable.md --scope-path implementation.txt

sed 's/^manifest_version=1$/manifest_version=2/' "$TMP/repo/manifest.txt" > "$TMP/repo/manifest.v2-missing-knowledge.txt"
expect_blocked_reason 'manifest v2 requires a Knowledge Loop manifest' "$GATE" g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace persistent --manifest "$TMP/repo/manifest.v2-missing-knowledge.txt" --deliverable deliverable.md --scope-path implementation.txt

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

printf 'PASS: SF-01/SF-02 red scenarios are wired\n'
