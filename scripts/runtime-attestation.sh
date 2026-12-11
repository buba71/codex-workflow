#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage: runtime-attestation.sh verify EVIDENCE [--expected-diff SHA256]
EOF
  exit 2
}

blocked() {
  printf 'BLOCKED: %s\n' "$1" >&2
  exit 1
}

[ "${1:-}" = verify ] || usage
[ "$#" -ge 2 ] || usage
evidence_file="$2"
expected_diff=''
shift 2
while [ "$#" -gt 0 ]; do
  case "$1" in
    --expected-diff)
      [ "$#" -eq 2 ] || usage
      expected_diff="$2"
      shift 2
      ;;
    *) usage ;;
  esac
done

[ -f "$evidence_file" ] || blocked "attestation is missing: $evidence_file"
declare -A evidence=()
while IFS= read -r line || [ -n "$line" ]; do
  [ -z "$line" ] && continue
  [[ "$line" = \#* ]] && continue
  [[ "$line" = *=* ]] || blocked 'malformed attestation line'
  key="${line%%=*}"
  value="${line#*=}"
  [[ "$key" =~ ^[a-z][a-z0-9_]*$ ]] || blocked "invalid attestation key: $key"
  [ -z "${evidence[$key]+x}" ] || blocked "duplicate attestation key: $key"
  [ -n "$value" ] || blocked "empty attestation value: $key"
  evidence["$key"]="$value"
done < "$evidence_file"

for key in attestation_version source task_id pipeline role runtime_kind runtime_id mission \
  request_file result_file request_digest result_digest diff_identity reviewer_uid \
  collector_uid independence verdict; do
  [ -n "${evidence[$key]:-}" ] || blocked "required attestation field is missing: $key"
done
[ "${evidence[attestation_version]}" = 1 ] || blocked 'unsupported attestation version'
[ "${evidence[source]}" = collector-attestation ] || blocked 'attestation source is not the collector'
[ -n "${evidence[pipeline]}" ] || blocked 'attestation pipeline is missing'
[ "${evidence[role]}" = reviewer ] || blocked 'attestation role is not reviewer'
[ "${evidence[independence]}" = reviewer-collector-separated ] || blocked 'Reviewer independence is not attested'
[ "${evidence[verdict]}" = PASS ] || blocked 'attestation verdict is not PASS'
[ -n "$expected_diff" ] || blocked 'expected diff fingerprint is required'
[ "${evidence[diff_identity]}" = "$expected_diff" ] || blocked 'attestation diff fingerprint mismatch'
[ -r "${evidence[request_file]}" ] || blocked 'attestation request is unreadable'
[ -r "${evidence[result_file]}" ] || blocked 'attestation result is unreadable'

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
CONTRACT="$SCRIPT_DIR/runtime-contract.sh"
request_digest="$(sha256sum "${evidence[request_file]}" | awk '{print $1}')"
result_digest="$(sha256sum "${evidence[result_file]}" | awk '{print $1}')"
[ "$request_digest" = "${evidence[request_digest]}" ] || blocked 'request digest mismatch'
[ "$result_digest" = "${evidence[result_digest]}" ] || blocked 'result digest mismatch'

"$CONTRACT" validate-request "${evidence[request_file]}" >/dev/null || blocked 'runtime request is invalid'
"$CONTRACT" validate-result "${evidence[result_file]}" >/dev/null || blocked 'runtime result is invalid'
"$CONTRACT" require-capabilities "${evidence[result_file]}" "${evidence[request_file]}" run_command filesystem_isolation >/dev/null || blocked 'runtime capabilities are not attested'

field() {
  local name="$1" file="$2"
  awk -F= -v key="$name" '$1 == key { print substr($0, index($0, "=") + 1); exit }' "$file"
}

[ "$(field task_id "${evidence[request_file]}")" = "${evidence[task_id]}" ] || blocked 'request task identity mismatch'
[ "$(field task_id "${evidence[result_file]}")" = "${evidence[task_id]}" ] || blocked 'result task identity mismatch'
[ "$(field runtime_kind "${evidence[request_file]}")" = "${evidence[runtime_kind]}" ] || blocked 'request runtime identity mismatch'
[ "$(field runtime_kind "${evidence[result_file]}")" = "${evidence[runtime_kind]}" ] || blocked 'result runtime identity mismatch'
[ "$(field runtime_id "${evidence[result_file]}")" = "${evidence[runtime_id]}" ] || blocked 'result execution identity mismatch'
[ "$(field mission "${evidence[request_file]}")" = "${evidence[mission]}" ] || blocked 'mission mismatch'
[ "$(field status "${evidence[result_file]}")" = PASS ] || blocked 'Reviewer result is not PASS'
[ "$(field diff_identity "${evidence[result_file]}")" = "${evidence[diff_identity]}" ] || blocked 'result diff fingerprint mismatch'
[ "$(field reviewer_uid "${evidence[result_file]}")" = "${evidence[reviewer_uid]}" ] || blocked 'Reviewer OS identity mismatch'
[ "${evidence[reviewer_uid]}" != "${evidence[collector_uid]}" ] || blocked 'Reviewer and collector identities overlap'
[ "$(stat -c '%u' "$evidence_file")" = "${evidence[collector_uid]}" ] || blocked 'attestation is not collector-owned'
[ ! -w "$evidence_file" ] || blocked 'attestation remains writable'

printf '%s\n' 'PASS: runtime-attestation'
