#!/usr/bin/env bash
set -euo pipefail

test "$(./greeting.sh)" = "knowledge-aware greeting"
printf 'PASS: greeting acceptance\n'
