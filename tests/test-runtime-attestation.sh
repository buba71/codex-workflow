#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ATTESTATION="$ROOT/scripts/runtime-attestation.sh"
CONTRACT="$ROOT/scripts/runtime-contract.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
ARCHIVE="${EVIDENCE_DIR:-}"
if [ -n "$ARCHIVE" ]; then
  mkdir -p "$ARCHIVE"
fi

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
expect_blocked() {
  local output
  if output="$($@ 2>&1)"; then fail "expected rejection: $*"; fi
  case "$output" in *'BLOCKED:'*) ;; *) fail "expected BLOCKED output: $output" ;; esac
}

command -v bwrap >/dev/null || fail 'bubblewrap is required for the real isolated Reviewer scenario'

git init -q "$TMP/repo"
git -C "$TMP/repo" config user.email test@example.invalid
git -C "$TMP/repo" config user.name test
git -C "$TMP/repo" remote add origin https://example.invalid/factory.git
git -C "$TMP/repo" checkout -q -b main
printf '%s\n' 'implementation-v1' > "$TMP/repo/implementation.txt"
printf '%s\n' 'deliverable' > "$TMP/repo/deliverable.md"
git -C "$TMP/repo" add implementation.txt deliverable.md
git -C "$TMP/repo" commit -qm initial
git -C "$TMP/repo" update-ref refs/remotes/origin/main HEAD
git -C "$TMP/repo" branch --set-upstream-to=origin/main main >/dev/null

mkdir -p "$TMP/reviewer" "$TMP/inbox" "$TMP/evidence"
cp "$TMP/repo/implementation.txt" "$TMP/reviewer/implementation.txt"
chmod 444 "$TMP/reviewer/implementation.txt"
diff_identity="$({
  printf 'path=implementation.txt\n'
  printf 'head='; git -C "$TMP/repo" rev-parse 'HEAD:implementation.txt'
  printf 'head_diff='; git -C "$TMP/repo" diff --no-ext-diff --binary HEAD -- implementation.txt | sha256sum | awk '{print $1}'
  printf 'worktree='; git -C "$TMP/repo" hash-object --no-filters -- implementation.txt
} | sha256sum | awk '{print $1}')"

cat > "$TMP/request" <<EOF
contract_version=1
kind=request
task_id=poc-attestation
runtime_kind=fixture-a
role=reviewer
mission=review implementation and security scope
workspace=/reviewer
required_capabilities=run_command,filesystem_isolation
knowledge_scope=task-scope
isolation_policy=read-only-reviewer-workspace
isolation_allowed_roots=/reviewer
isolation_denied_roots=/evidence
EOF
request_digest="$(sha256sum "$TMP/request" | awk '{print $1}')"

bwrap --unshare-user --uid 65534 --gid 65534 \
  --ro-bind /usr /usr --ro-bind /bin /bin --ro-bind /lib /lib --ro-bind /lib64 /lib64 \
  --proc /proc --dev /dev --ro-bind "$TMP/reviewer" /reviewer \
  --bind "$TMP/inbox" /inbox --setenv REQUEST_DIGEST "$request_digest" \
  --setenv DIFF_IDENTITY "$diff_identity" \
  /bin/sh -c '
    set -eu
    implementation_write=BLOCKED
    own_proof_write=BLOCKED
    if printf tampered > /reviewer/implementation.txt 2>/dev/null; then implementation_write=ALLOWED; fi
    if printf tampered > /evidence/attestation 2>/dev/null; then own_proof_write=ALLOWED; fi
    {
      printf "%s\n" contract_version=1 kind=result task_id=poc-attestation runtime_kind=fixture-a
      printf "%s\n" runtime_id=fixture-a-reviewer-001 status=PASS
      printf "%s\n" capabilities=run_command,filesystem_isolation
      printf "%s\n" capabilities_attested=run_command,filesystem_isolation
      printf "%s\n" isolation_status=ATTESTED isolation_evidence=black-box-bwrap
      printf "%s\n" isolation_allowed_roots=/reviewer isolation_denied_roots=/evidence
      printf "%s\n" evidence_source=infrastructure
      printf "%s\n" request_digest="$REQUEST_DIGEST" diff_identity="$DIFF_IDENTITY"
      printf "%s\n" reviewer_uid="$(id -u)" implementation_write="$implementation_write" own_proof_write="$own_proof_write"
    } > /inbox/result
  '

"$CONTRACT" require-capabilities "$TMP/inbox/result" "$TMP/request" run_command filesystem_isolation >/dev/null
result_digest="$(sha256sum "$TMP/inbox/result" | awk '{print $1}')"
collector_uid="$(id -u)"
reviewer_uid="$(awk -F= '$1 == "reviewer_uid" { print $2 }' "$TMP/inbox/result")"
request_file="$TMP/request"
result_file="$TMP/inbox/result"
if [ -n "$ARCHIVE" ]; then
  cp "$request_file" "$ARCHIVE/request"
  cp "$result_file" "$ARCHIVE/result"
  request_file="$ARCHIVE/request"
  result_file="$ARCHIVE/result"
  request_digest="$(sha256sum "$request_file" | awk '{print $1}')"
  result_digest="$(sha256sum "$result_file" | awk '{print $1}')"
fi
cat > "$TMP/evidence/attestation" <<EOF
attestation_version=1
source=collector-attestation
task_id=poc-attestation
pipeline=feature-development
role=reviewer
runtime_kind=fixture-a
runtime_id=fixture-a-reviewer-001
mission=review implementation and security scope
request_file=$request_file
result_file=$result_file
request_digest=$request_digest
result_digest=$result_digest
diff_identity=$diff_identity
reviewer_uid=$reviewer_uid
collector_uid=$collector_uid
independence=reviewer-collector-separated
verdict=PASS
EOF
chmod 444 "$TMP/evidence/attestation"

if [ -n "$ARCHIVE" ]; then
  cp "$TMP/evidence/attestation" "$ARCHIVE/attestation"
  chmod 444 "$ARCHIVE/attestation"
fi

"$ATTESTATION" verify "$TMP/evidence/attestation" --expected-diff "$diff_identity"
case "$(awk -F= '$1 == "implementation_write" { print $2 }' "$TMP/inbox/result")" in BLOCKED) ;; *) fail 'Reviewer modified implementation' ;; esac
case "$(awk -F= '$1 == "own_proof_write" { print $2 }' "$TMP/inbox/result")" in BLOCKED) ;; *) fail 'Reviewer modified own proof' ;; esac

cp "$TMP/evidence/attestation" "$TMP/evidence/tampered"
sed -i 's/^diff_identity=.*/diff_identity=stale/' "$TMP/evidence/tampered"
expect_blocked "$ATTESTATION" verify "$TMP/evidence/tampered" --expected-diff "$diff_identity"

write_native_evidence() {
  local role="$1" runtime="$2" mission="$3" path="$4"
  cat > "$path" <<EOF
source=native-delegation
role=$role
runtime_id=$runtime
mission=$mission
status=COMPLETED
result=PASS
task_id=poc-attestation
pipeline=feature-development
EOF
}

write_native_evidence planner runtime-planner 'plan scope' "$TMP/planner.native"
write_native_evidence backend runtime-implementation 'implement scope' "$TMP/backend.native"
write_native_evidence qa runtime-qa 'validate scope' "$TMP/qa.native"
for gate in g0 g1 g2 g3; do
  case "$gate" in
    g0) source=orchestrator-deterministic; role=orchestrator; runtime=orchestrator; mission=preflight ;;
    g1) source=native-delegation; role=planner; runtime=runtime-planner; mission='plan scope' ;;
    g2) source=native-delegation; role=backend; runtime=runtime-implementation; mission='implement scope' ;;
    g3) source=native-delegation; role=qa; runtime=runtime-qa; mission='validate scope' ;;
  esac
  cat > "$TMP/gate-$gate" <<EOF
source=$source
gate=$(printf '%s' "$gate" | tr '[:lower:]' '[:upper:]')
task_id=poc-attestation
pipeline=feature-development
result=PASS
role=$role
runtime_id=$runtime
mission=$mission
subject=project
repo_root=$TMP/repo
remote=https://example.invalid/factory.git
branch=main
upstream=origin/main
workspace=$TMP/repo
EOF
  if [ "$gate" = g0 ]; then printf 'check=sf-preflight\n' >> "$TMP/gate-$gate"; fi
done
cat > "$TMP/gate-g4" <<EOF
source=collector-attestation
gate=G4
task_id=poc-attestation
pipeline=feature-development
result=PASS
subject=project
repo_root=$TMP/repo
remote=https://example.invalid/factory.git
branch=main
upstream=origin/main
workspace=$TMP/repo
diff_identity=$diff_identity
attestation_file=$TMP/evidence/attestation
EOF
cat > "$TMP/manifest" <<EOF
manifest_version=1
task_id=poc-attestation
pipeline=feature-development
repo_root=$TMP/repo
branch=main
upstream=origin/main
workspace=$TMP/repo
diff_identity=$diff_identity
required_agents_g0=planner,backend,qa,reviewer
required_agents_g1=planner,backend,qa,reviewer
agents_version_g0=1
agents_version_g1=1
g0_status=PASS
g1_status=PASS
g2_status=PASS
g3_status=PASS
g4_status=PASS
g5_status=READY
g5_technical_status=READY
human_validation=PENDING
g5_final_status=PENDING
g3_initial_status=PASS
g3_final_status=PASS
g3_transition_evidence=not-applicable
implementation_owner=runtime-implementation
qa_owner=runtime-qa
reviewer_runtime_id=fixture-a-reviewer-001
g4_fingerprint=$diff_identity
scope_path=implementation.txt
gate_evidence_g0=$TMP/gate-g0
gate_evidence_g1=$TMP/gate-g1
gate_evidence_g2=$TMP/gate-g2
gate_evidence_g3=$TMP/gate-g3
gate_evidence_g4=$TMP/gate-g4
activation=planner|runtime-planner|plan scope|COMPLETED|PASS|$TMP/planner.native
activation=backend|runtime-implementation|implement scope|COMPLETED|PASS|$TMP/backend.native
activation=qa|runtime-qa|validate scope|COMPLETED|PASS|$TMP/qa.native
activation=reviewer|fixture-a-reviewer-001|review implementation and security scope|COMPLETED|PASS|$TMP/evidence/attestation
EOF

gate_output="$($ROOT/scripts/sf-agent-gate.sh g5 --repo "$TMP/repo" --remote https://example.invalid/factory.git \
  --branch main --upstream origin/main --workspace persistent --manifest "$TMP/manifest" \
  --deliverable deliverable.md --scope-path implementation.txt)"
printf '%s\n' "$gate_output"
case "$gate_output" in *'PASS: g5-technical'*) ;; *) fail 'collector attestation did not pass G5 technical gate' ;; esac

sed 's/runtime_kind=fixture-a/runtime_kind=fixture-b/g' "$TMP/request" > "$TMP/request.fixture-b"
sed 's/runtime_kind=fixture-a/runtime_kind=fixture-b/; s/runtime_id=fixture-a-reviewer-001/runtime_id=fixture-b-reviewer-001/' "$TMP/inbox/result" > "$TMP/result.fixture-b"
"$CONTRACT" validate-request "$TMP/request.fixture-b" >/dev/null
"$CONTRACT" validate-result "$TMP/result.fixture-b" >/dev/null
"$CONTRACT" require-capabilities "$TMP/result.fixture-b" "$TMP/request.fixture-b" run_command filesystem_isolation >/dev/null
if [ -n "$ARCHIVE" ]; then
  rm -rf "$TMP/reviewer" "$TMP/inbox" "$TMP/evidence"
  rm -f "$TMP/request" "$TMP/result.fixture-b" "$TMP/request.fixture-b"
  "$ATTESTATION" verify "$ARCHIVE/attestation" --expected-diff "$diff_identity"
fi
printf 'PASS: portable contract accepts fixture-b without a second execution\n'

printf 'PASS: runtime attestation scenarios\n'
