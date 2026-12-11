#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd -P)"
TOOL="$ROOT/scripts/km03-capitalization.py"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
test -f "$TOOL" || fail 'production tool missing'
expect_fail() {
  if "$@" >"$TMP/stdout" 2>"$TMP/stderr"; then
    fail "expected failure: $*"
  fi
}

mkdir -p "$TMP/sources" "$TMP/out"
cat >"$TMP/sources/approved.md" <<'EOF'
# Fictional source

## Candidate: Safe lesson
When a fictional gate fails, preserve the evidence before changing the fixture.
Contact alice@example.test and inspect /srv/client-alpha/run/123e4567-e89b-12d3-a456-426614174000.

## Candidate: Duplicate lesson
The same fictional lesson is stable.

## Candidate: Duplicate lesson copy
The same fictional lesson is stable.
EOF
cat >"$TMP/sources/unauthorized.md" <<'EOF'
## Candidate: Must not read
This source is not authorized.
EOF
cat >"$TMP/manifest.tsv" <<EOF
approved	$TMP/sources/approved.md	engineering	AUTHORIZED	ANONYMIZED	LOCAL_EXPORT
unauthorized	$TMP/sources/unauthorized.md	engineering	DENIED	ANONYMIZED	LOCAL_EXPORT
EOF

expect_fail python3 "$TOOL" prepare --manifest "$TMP/manifest.tsv" --source-root "$TMP/sources" --out "$TMP/out"
grep -Fq 'not authorized' "$TMP/stderr" || fail 'unauthorized source was not rejected'

cat >"$TMP/manifest-authorized.tsv" <<EOF
approved	$TMP/sources/approved.md	engineering	AUTHORIZED	ANONYMIZED	LOCAL_EXPORT
EOF
python3 "$TOOL" prepare --manifest "$TMP/manifest-authorized.tsv" --source-root "$TMP/sources" --out "$TMP/out"
test "$(find "$TMP/out/candidates" -type f -name '*.json' | wc -l)" -eq 2 || fail 'duplicate candidates were not removed'
grep -R -Fq '[REDACTED_EMAIL]' "$TMP/out/candidates" || fail 'email was not anonymized'
grep -R -Fq '[REDACTED_PATH]' "$TMP/out/candidates" || fail 'path was not anonymized'
grep -R -Fq '"status": "PENDING"' "$TMP/out" || fail 'candidate was not pending'

expect_fail python3 "$TOOL" checkpoint --out "$TMP/out" --file "$TMP/checkpoint.json"
grep -Fq 'pending candidates' "$TMP/stderr" || fail 'checkpoint accepted unvalidated candidates'

while IFS= read -r candidate; do
  python3 "$TOOL" validate --candidate "$candidate" --reviewer human@example.test --scope engineering --decision APPROVED --timestamp 2026-12-10T12:00:00Z
done < <(find "$TMP/out/candidates" -type f -name '*.json' | sort)
python3 "$TOOL" lint --out "$TMP/out"
python3 "$TOOL" checkpoint --out "$TMP/out" --file "$TMP/checkpoint.json"
test -s "$TMP/checkpoint.json" || fail 'checkpoint was not written'
test ! -e "$TMP/out/published" || fail 'published output was created'

mkdir -p "$TMP/outside"
ln -s "$TMP/outside" "$TMP/sources/escape"
cat >"$TMP/manifest-escape.tsv" <<EOF
escape	$TMP/sources/escape/secret.md	engineering	AUTHORIZED	ANONYMIZED	LOCAL_EXPORT
EOF
expect_fail python3 "$TOOL" prepare --manifest "$TMP/manifest-escape.tsv" --source-root "$TMP/sources" --out "$TMP/out-escape"
grep -Fq 'outside source root' "$TMP/stderr" || fail 'symlink escape was not rejected'

cat >"$TMP/manifest-unattested.tsv" <<EOF
wiki	$TMP/sources/approved.md	engineering	AUTHORIZED	ANONYMIZED	CLIENT_WIKI
EOF
expect_fail python3 "$TOOL" prepare --manifest "$TMP/manifest-unattested.tsv" --source-root "$TMP/sources" --out "$TMP/out-unattested"
grep -Fq 'not locally attested' "$TMP/stderr" || fail 'unattested Wiki source was not rejected'

printf 'PASS: KM-03 capitalization scenarios\n'
