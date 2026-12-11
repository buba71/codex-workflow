#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TOOL="$ROOT/scripts/km03-capitalization.py"
CHECKPOINT="$ROOT/docs/evidence/km-03/pilot-01/checkpoint.json"
CANDIDATES="$ROOT/docs/evidence/km-03/pilot-01"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
expect_pass() { "$@" >/dev/null || fail "expected pass: $*"; }

mkdir -p "$TMP/wiki/concepts"
cat > "$TMP/wiki/concepts/existing.md" <<'EOF'
---
title: Existing preserved lesson
fingerprint: 2c4b11d3fe1c93d1a4eb0ecc26b504aedc48439156f423ea163a09e0fc03b254
---

Existing article used to prove duplicate suppression.
EOF

output="$TMP/promote.out"
python3 "$TOOL" promote --checkpoint "$CHECKPOINT" --candidates "$CANDIDATES" --wiki "$TMP" >"$output" || fail 'promotion failed'
grep -Fq 'DEDUPLICATED: 2c4b11d3fe1c93d1.json' "$output" || fail 'existing duplicate was not suppressed'
grep -Fq 'PROMOTED: 4b854107c984e288.json' "$output" || fail 'approved secret-safe candidate was not promoted'
grep -Fq 'PROMOTED: ec6af0ca1a3f0e56.json' "$output" || fail 'approved technical candidate was not promoted'

test "$(find "$TMP/wiki/concepts" -type f -name '*.md' | wc -l)" -eq 3 || fail 'unexpected article count'
article="$TMP/wiki/concepts/secret-bearing-note.md"
grep -Fq 'checkpoint: PILOT-01' "$article" || fail 'checkpoint provenance missing'
grep -Fq 'checkpoint_status: SEALED' "$article" || fail 'checkpoint status missing'
grep -Fq 'source_path: sources/sensitive.md' "$article" || fail 'source provenance missing'
grep -Fq 'candidate_file: 4b854107c984e288.json' "$article" || fail 'candidate provenance missing'
grep -Fq '[REDACTED_SECRET]' "$article" || fail 'redacted approved content was not preserved'

query_output="$TMP/query.out"
python3 "$TOOL" query --wiki "$TMP" --query 'preserve evidence' >"$query_output" || fail 'targeted mission query failed'
grep -Fq 'Duplicate technical lesson' "$query_output" || fail 'targeted mission query found no promoted knowledge'
grep -Fq 'source_path=sources/technical.md' "$query_output" || fail 'query omitted provenance'

printf 'PASS: KM-03 Wiki promotion and targeted reuse\n'
