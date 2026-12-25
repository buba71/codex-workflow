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
CHECKPOINT_SHA256="$(sha256sum "$CHECKPOINT" | awk '{print $1}')"
printf 'gate=G5\nresult=PASS\nhuman_validation=APPROVED\ng5_final_status=PASS\ntask_id=test-task\nrepo_root=test-repo\nmission=test-mission\ncheckpoint_sha256=%s\n' "$CHECKPOINT_SHA256" > "$TMP/g5-proof"
printf 'status=APPROVED\nscope=engineering\ntask_id=test-task\nrepo_root=test-repo\ncheckpoint_sha256=%s\nmission=test-mission\napproved_by=test-reviewer\napproved_at=2026-12-25\n' "$CHECKPOINT_SHA256" > "$TMP/write-auth"
python3 "$TOOL" promote --checkpoint "$CHECKPOINT" --candidates "$CANDIDATES" --wiki "$TMP" --g5-proof "$TMP/g5-proof" --write-auth "$TMP/write-auth" >"$output" || fail 'promotion failed'
if python3 "$TOOL" promote --checkpoint "$CHECKPOINT" --candidates "$CANDIDATES" --wiki "$TMP/no-proof" --write-auth "$TMP/write-auth" >/dev/null 2>&1; then fail 'promotion without G5 proof was accepted'; fi
printf 'gate=G5\nresult=FAIL\n' > "$TMP/bad-proof"
if python3 "$TOOL" promote --checkpoint "$CHECKPOINT" --candidates "$CANDIDATES" --wiki "$TMP/no-proof-2" --g5-proof "$TMP/bad-proof" --write-auth "$TMP/write-auth" >/dev/null 2>&1; then fail 'tampered G5 proof was accepted'; fi
printf 'status=APPROVED\nscope=agentic-engineering\ncheckpoint_sha256=%s\nmission=test-mission\napproved_by=test-reviewer\napproved_at=2026-12-25\n' "$CHECKPOINT_SHA256" > "$TMP/wrong-auth"
if python3 "$TOOL" promote --checkpoint "$CHECKPOINT" --candidates "$CANDIDATES" --wiki "$TMP/no-proof-3" --g5-proof "$TMP/g5-proof" --write-auth "$TMP/wrong-auth" >/dev/null 2>&1; then fail 'mismatched write authorization was accepted'; fi
printf 'status=APPROVED\nscope=engineering\ntask_id=test-task\nrepo_root=test-repo\ncheckpoint_sha256=%s\nmission=other-mission\napproved_by=test-reviewer\napproved_at=2026-12-25\n' "$CHECKPOINT_SHA256" > "$TMP/wrong-mission-auth"
if python3 "$TOOL" promote --checkpoint "$CHECKPOINT" --candidates "$CANDIDATES" --wiki "$TMP/no-proof-4" --g5-proof "$TMP/g5-proof" --write-auth "$TMP/wrong-mission-auth" >/dev/null 2>&1; then fail 'mission-mismatched authorization was accepted'; fi
cp "$CHECKPOINT" "$TMP/late-checkpoint.json"
python3 - "$TMP/late-checkpoint.json" <<'PY'
import json, sys
p = sys.argv[1]
d = json.load(open(p, encoding='utf-8'))
d['candidates'].append({'file': 'missing-late.json', 'sha256': 'deadbeef'})
json.dump(d, open(p, 'w', encoding='utf-8'))
PY
LATE_SHA256="$(sha256sum "$TMP/late-checkpoint.json" | awk '{print $1}')"
sed "s/checkpoint_sha256=$CHECKPOINT_SHA256/checkpoint_sha256=$LATE_SHA256/" "$TMP/g5-proof" > "$TMP/late-g5-proof"
sed "s/checkpoint_sha256=$CHECKPOINT_SHA256/checkpoint_sha256=$LATE_SHA256/" "$TMP/write-auth" > "$TMP/late-write-auth"
if python3 "$TOOL" promote --checkpoint "$TMP/late-checkpoint.json" --candidates "$CANDIDATES" --wiki "$TMP/late-wiki" --g5-proof "$TMP/late-g5-proof" --write-auth "$TMP/late-write-auth" >/dev/null 2>&1; then fail 'late invalid candidate was accepted'; fi
test ! -e "$TMP/late-wiki" || fail 'late validation partially wrote Wiki files'
cp -R "$CANDIDATES" "$TMP/malformed-candidates"
cp "$CHECKPOINT" "$TMP/malformed-checkpoint.json"
python3 - "$TMP/malformed-candidates/4b854107c984e288.json" "$TMP/malformed-checkpoint.json" <<'PY'
import hashlib, json, sys
candidate, checkpoint = sys.argv[1:]
data = json.load(open(candidate, encoding='utf-8'))
data['provenance'] = 'malformed'
json.dump(data, open(candidate, 'w', encoding='utf-8'))
checkpoint_data = json.load(open(checkpoint, encoding='utf-8'))
for entry in checkpoint_data['candidates']:
    if entry['file'] == '4b854107c984e288.json':
        entry['sha256'] = hashlib.sha256(open(candidate, 'rb').read()).hexdigest()
json.dump(checkpoint_data, open(checkpoint, 'w', encoding='utf-8'))
PY
MALFORMED_SHA256="$(sha256sum "$TMP/malformed-checkpoint.json" | awk '{print $1}')"
sed "s/checkpoint_sha256=$CHECKPOINT_SHA256/checkpoint_sha256=$MALFORMED_SHA256/" "$TMP/g5-proof" > "$TMP/malformed-g5-proof"
sed "s/checkpoint_sha256=$CHECKPOINT_SHA256/checkpoint_sha256=$MALFORMED_SHA256/" "$TMP/write-auth" > "$TMP/malformed-write-auth"
if python3 "$TOOL" promote --checkpoint "$TMP/malformed-checkpoint.json" --candidates "$TMP/malformed-candidates" --wiki "$TMP/malformed-wiki" --g5-proof "$TMP/malformed-g5-proof" --write-auth "$TMP/malformed-write-auth" >/dev/null 2>&1; then fail 'malformed provenance was accepted'; fi
test ! -e "$TMP/malformed-wiki" || fail 'malformed provenance caused partial Wiki writes'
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
