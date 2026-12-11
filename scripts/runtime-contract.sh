#!/usr/bin/env bash
set -euo pipefail

usage() {
  cat >&2 <<'EOF'
usage:
  runtime-contract.sh validate-request FILE
  runtime-contract.sh validate-result FILE
  runtime-contract.sh require-capabilities RESULT REQUEST CAPABILITY [...]
EOF
  exit 2
}

blocked() {
  printf 'BLOCKED: %s\n' "$1" >&2
  exit 1
}

load_record() {
  local file="$1" line key value
  [ -f "$file" ] || blocked "record is missing: $file"
  declare -gA record=()
  while IFS= read -r line || [ -n "$line" ]; do
    [ -z "$line" ] && continue
    [[ "$line" = \#* ]] && continue
    [[ "$line" = *=* ]] || blocked 'malformed record line'
    key="${line%%=*}"
    value="${line#*=}"
    [[ "$key" =~ ^[a-z][a-z0-9_]*$ ]] || blocked "invalid record key: $key"
    [ -z "${record[$key]+x}" ] || blocked "duplicate record key: $key"
    [ -n "$value" ] || blocked "empty record value: $key"
    record["$key"]="$value"
  done < "$file"
}

require_fields() {
  local key
  for key in "$@"; do
    [ -n "${record[$key]:-}" ] || blocked "required field is missing: $key"
  done
}

csv_contains() {
  local list=",$1," needle=",$2,"
  [[ "$list" == *"$needle"* ]]
}

validate_csv() {
  local field="$1" item
  [[ "${record[$field]}" != ,* ]] || blocked "empty list item: $field"
  [[ "${record[$field]}" != *, ]] || blocked "empty list item: $field"
  [[ "${record[$field]}" != *,*,,* ]] || blocked "empty list item: $field"
  IFS=',' read -r -a items <<< "${record[$field]}"
  for item in "${items[@]}"; do
    [[ "$item" =~ ^[a-z][a-z0-9_]*$ ]] || blocked "invalid list item in $field: $item"
  done
}

validate_request() {
  load_record "$1"
  require_fields contract_version kind task_id runtime_kind role mission workspace \
    required_capabilities knowledge_scope isolation_policy isolation_allowed_roots \
    isolation_denied_roots
  validate_csv required_capabilities
  [ "${record[contract_version]}" = 1 ] || blocked 'unsupported contract version'
  [ "${record[kind]}" = request ] || blocked 'record is not a request'
  printf 'PASS: request\n'
}

validate_result() {
  load_record "$1"
  require_fields contract_version kind task_id runtime_kind runtime_id status \
    capabilities capabilities_attested isolation_status isolation_evidence \
    isolation_allowed_roots isolation_denied_roots evidence_source
  validate_csv capabilities
  validate_csv capabilities_attested
  [ "${record[contract_version]}" = 1 ] || blocked 'unsupported contract version'
  [ "${record[kind]}" = result ] || blocked 'record is not a result'
  case "${record[status]}" in PASS|FAIL|BLOCKED|NOT_RUN) ;; *) blocked 'invalid result status' ;; esac
  case "${record[isolation_status]}" in ATTESTED|UNATTESTED|UNAVAILABLE) ;; *) blocked 'invalid isolation status' ;; esac
  case "${record[evidence_source]}" in native|adapter|infrastructure) ;; *) blocked 'invalid evidence source' ;; esac
  if [ "${record[isolation_status]}" = ATTESTED ]; then
    csv_contains "${record[capabilities]}" filesystem_isolation || blocked 'isolation is attested without declared capability'
    csv_contains "${record[capabilities_attested]}" filesystem_isolation || blocked 'filesystem isolation is not attested'
    [ "${record[isolation_allowed_roots]}" != none ] || blocked 'allowed isolation roots are missing'
    [ "${record[isolation_denied_roots]}" != none ] || blocked 'denied isolation roots are missing'
    [ "${record[evidence_source]}" != adapter ] || blocked 'adapter declaration is not infrastructure attestation'
  fi
  printf 'PASS: result\n'
}

require_capabilities() {
  local file="$1" request_file="$2" capability key
  shift 2
  [ "$#" -gt 0 ] || usage
  load_record "$file"
  declare -A result=()
  for key in "${!record[@]}"; do result["$key"]="${record[$key]}"; done
  validate_result "$file" >/dev/null
  load_record "$request_file"
  validate_request "$request_file" >/dev/null
  [ "${result[task_id]}" = "${record[task_id]}" ] || blocked 'result task_id does not match request'
  [ "${result[runtime_kind]}" = "${record[runtime_kind]}" ] || blocked 'result runtime_kind does not match request'
  for capability in "$@"; do
    csv_contains "${result[capabilities]}" "$capability" || blocked "capability is unavailable: $capability"
    csv_contains "${result[capabilities_attested]}" "$capability" || blocked "capability is not attested: $capability"
    if [ "$capability" = filesystem_isolation ]; then
      [ "${result[isolation_status]}" = ATTESTED ] || blocked 'filesystem isolation is not effectively attested'
      [ "${result[isolation_allowed_roots]}" = "${record[isolation_allowed_roots]}" ] || blocked 'attested allowed roots do not match request'
      [ "${result[isolation_denied_roots]}" = "${record[isolation_denied_roots]}" ] || blocked 'attested denied roots do not match request'
      [ "${result[isolation_allowed_roots]}" != none ] || blocked 'allowed isolation roots are missing'
      [ "${result[isolation_denied_roots]}" != none ] || blocked 'denied isolation roots are missing'
      [ "${result[evidence_source]}" != adapter ] || blocked 'filesystem isolation has only an adapter declaration'
    fi
  done
  printf 'PASS: required-capabilities\n'
}

[ "$#" -ge 2 ] || usage
case "$1" in
  validate-request) [ "$#" = 2 ] || usage; validate_request "$2" ;;
  validate-result) [ "$#" = 2 ] || usage; validate_result "$2" ;;
  require-capabilities) require_capabilities "$2" "${@:3}" ;;
  *) usage ;;
esac
