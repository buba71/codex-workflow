#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd -P)"
CONTRACT="$ROOT_DIR/scripts/runtime-contract.sh"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cat > "$TMP_DIR/request.ok" <<'EOF'
contract_version=1
kind=request
task_id=fixture-1
runtime_kind=fixture
role=qa
mission=check contract
workspace=fixture-workspace
required_capabilities=run_command,filesystem_isolation
knowledge_scope=transversal-fixture
isolation_policy=deny-by-default
isolation_allowed_roots=/fixture/allowed;/fixture/project
isolation_denied_roots=/fixture/client
EOF

cat > "$TMP_DIR/result.ok" <<'EOF'
contract_version=1
kind=result
task_id=fixture-1
runtime_kind=fixture
runtime_id=fixture-runtime-1
status=PASS
capabilities=run_command,filesystem_isolation
capabilities_attested=run_command,filesystem_isolation
isolation_status=ATTESTED
isolation_evidence=fixture-black-box-test
isolation_allowed_roots=/fixture/allowed;/fixture/project
isolation_denied_roots=/fixture/client
evidence_source=infrastructure
EOF

cat > "$TMP_DIR/result.missing" <<'EOF'
contract_version=1
kind=result
task_id=fixture-1
runtime_kind=fixture
runtime_id=fixture-runtime-1
status=PASS
capabilities=run_command
capabilities_attested=run_command
isolation_status=UNAVAILABLE
isolation_evidence=none
isolation_allowed_roots=none
isolation_denied_roots=none
evidence_source=adapter
EOF

cat > "$TMP_DIR/result.declared-only" <<'EOF'
contract_version=1
kind=result
task_id=fixture-1
runtime_kind=fixture
runtime_id=fixture-runtime-1
status=PASS
capabilities=run_command,filesystem_isolation
capabilities_attested=run_command
isolation_status=UNATTESTED
isolation_evidence=declared-by-adapter
isolation_allowed_roots=/fixture/allowed;/fixture/project
isolation_denied_roots=/fixture/client
evidence_source=adapter
EOF

cat > "$TMP_DIR/result.wrong-allowed-root" <<'EOF'
contract_version=1
kind=result
task_id=fixture-1
runtime_kind=fixture
runtime_id=fixture-runtime-1
status=PASS
capabilities=run_command,filesystem_isolation
capabilities_attested=run_command,filesystem_isolation
isolation_status=ATTESTED
isolation_evidence=fixture-black-box-test
isolation_allowed_roots=/totally-unrelated-root
isolation_denied_roots=/fixture/client
evidence_source=infrastructure
EOF

cat > "$TMP_DIR/result.wrong-denied-root" <<'EOF'
contract_version=1
kind=result
task_id=fixture-1
runtime_kind=fixture
runtime_id=fixture-runtime-1
status=PASS
capabilities=run_command,filesystem_isolation
capabilities_attested=run_command,filesystem_isolation
isolation_status=ATTESTED
isolation_evidence=fixture-black-box-test
isolation_allowed_roots=/fixture/allowed;/fixture/project
isolation_denied_roots=/not-the-client-root
evidence_source=infrastructure
EOF

cat > "$TMP_DIR/result.wrong-task" <<'EOF'
contract_version=1
kind=result
task_id=fixture-other-task
runtime_kind=fixture
runtime_id=fixture-runtime-1
status=PASS
capabilities=run_command,filesystem_isolation
capabilities_attested=run_command,filesystem_isolation
isolation_status=ATTESTED
isolation_evidence=fixture-black-box-test
isolation_allowed_roots=/fixture/allowed;/fixture/project
isolation_denied_roots=/fixture/client
evidence_source=infrastructure
EOF

cat > "$TMP_DIR/result.wrong-runtime-kind" <<'EOF'
contract_version=1
kind=result
task_id=fixture-1
runtime_kind=other-fixture
runtime_id=fixture-runtime-1
status=PASS
capabilities=run_command,filesystem_isolation
capabilities_attested=run_command,filesystem_isolation
isolation_status=ATTESTED
isolation_evidence=fixture-black-box-test
isolation_allowed_roots=/fixture/allowed;/fixture/project
isolation_denied_roots=/fixture/client
evidence_source=infrastructure
EOF

cat > "$TMP_DIR/duplicate" <<'EOF'
contract_version=1
kind=request
task_id=fixture-1
task_id=fixture-duplicate
EOF

cat > "$TMP_DIR/malformed-list" <<'EOF'
contract_version=1
kind=request
task_id=fixture-1
runtime_kind=fixture
role=qa
mission=check contract
workspace=fixture-workspace
required_capabilities=run_command,,filesystem_isolation
knowledge_scope=transversal-fixture
isolation_policy=deny-by-default
EOF

cat > "$TMP_DIR/trailing-list" <<'EOF'
contract_version=1
kind=request
task_id=fixture-1
runtime_kind=fixture
role=qa
mission=check contract
workspace=fixture-workspace
required_capabilities=run_command,
knowledge_scope=transversal-fixture
isolation_policy=deny-by-default
EOF

expect_blocked() {
  if "$@" >"$TMP_DIR/stdout" 2>"$TMP_DIR/stderr"; then
    echo "expected BLOCKED: $*" >&2
    exit 1
  fi
  grep -Fq 'BLOCKED:' "$TMP_DIR/stderr"
}

"$CONTRACT" validate-request "$TMP_DIR/request.ok" | grep -Fx 'PASS: request'
"$CONTRACT" validate-result "$TMP_DIR/result.ok" | grep -Fx 'PASS: result'
"$CONTRACT" require-capabilities "$TMP_DIR/result.ok" "$TMP_DIR/request.ok" run_command filesystem_isolation | grep -Fx 'PASS: required-capabilities'
expect_blocked "$CONTRACT" require-capabilities "$TMP_DIR/result.missing" "$TMP_DIR/request.ok" filesystem_isolation
expect_blocked "$CONTRACT" require-capabilities "$TMP_DIR/result.declared-only" "$TMP_DIR/request.ok" filesystem_isolation
expect_blocked "$CONTRACT" require-capabilities "$TMP_DIR/result.wrong-allowed-root" "$TMP_DIR/request.ok" filesystem_isolation
expect_blocked "$CONTRACT" require-capabilities "$TMP_DIR/result.wrong-denied-root" "$TMP_DIR/request.ok" filesystem_isolation
expect_blocked "$CONTRACT" require-capabilities "$TMP_DIR/result.wrong-task" "$TMP_DIR/request.ok" filesystem_isolation
expect_blocked "$CONTRACT" require-capabilities "$TMP_DIR/result.wrong-runtime-kind" "$TMP_DIR/request.ok" filesystem_isolation
expect_blocked "$CONTRACT" validate-request "$TMP_DIR/duplicate"
expect_blocked "$CONTRACT" validate-request "$TMP_DIR/malformed-list"
expect_blocked "$CONTRACT" validate-request "$TMP_DIR/trailing-list"

if rg -n -i 'codex' "$ROOT_DIR/contracts" "$ROOT_DIR/scripts/runtime-contract.sh"; then
  echo 'Factory Core contract unexpectedly depends on Codex' >&2
  exit 1
fi

echo 'PASS: runtime contract scenarios'
