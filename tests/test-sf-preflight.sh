#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PREFLIGHT="$ROOT/scripts/sf-preflight.sh"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

fail() { printf 'FAIL: %s\n' "$1" >&2; exit 1; }
expect_pass() { "$@" >/dev/null || fail "expected pass: $*"; }
expect_fail() { if "$@" >/dev/null 2>&1; then fail "expected failure: $*"; fi; }

git init -q "$TMP/repo"
git -C "$TMP/repo" config user.email test@example.invalid
git -C "$TMP/repo" config user.name test
git -C "$TMP/repo" remote add origin https://example.invalid/factory.git
git -C "$TMP/repo" checkout -q -b main
touch "$TMP/repo/deliverable.md"
git -C "$TMP/repo" add deliverable.md
git -C "$TMP/repo" commit -qm initial
git -C "$TMP/repo" update-ref refs/remotes/origin/main HEAD
git -C "$TMP/repo" branch --set-upstream-to=origin/main main >/dev/null

common=(--repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --upstream origin/main --deliverable deliverable.md)
without_upstream=(--repo "$TMP/repo" --remote https://example.invalid/factory.git --branch main --deliverable deliverable.md)

expect_pass "$PREFLIGHT" g0 "${common[@]}" --workspace persistent
expect_pass "$PREFLIGHT" g5 "${common[@]}" --workspace persistent
git init -q "$TMP/target"
git -C "$TMP/target" config user.email test@example.invalid
git -C "$TMP/target" config user.name test
git -C "$TMP/target" remote add origin https://example.invalid/project.git
git -C "$TMP/target" checkout -q -b main
printf 'target\n' > "$TMP/target/target.txt"
git -C "$TMP/target" add target.txt
git -C "$TMP/target" commit -qm initial
git -C "$TMP/target" update-ref refs/remotes/origin/main HEAD
git -C "$TMP/target" branch --set-upstream-to=origin/main main >/dev/null
target_output="$($PREFLIGHT g0 --repo "$TMP/target" --remote https://example.invalid/factory.git --branch main --upstream origin/main --workspace temporary --purpose test --subject factory --factory-root "$ROOT" 2>&1 || true)"
case "$target_output" in *'FAIL: factory preflight cannot validate project target'*) ;; *) fail 'Factory preflight must reject project target identity' ;; esac
expect_fail "$PREFLIGHT" g0 "${common[@]}" --repo "$TMP/other"
expect_fail "$PREFLIGHT" g0 "${common[@]}" --remote https://example.invalid/unexpected.git
expect_fail "$PREFLIGHT" g0 "${common[@]}" --branch wrong
expect_fail "$PREFLIGHT" g0 "${without_upstream[@]}" --workspace persistent
expect_fail "$PREFLIGHT" g0 "${common[@]}" --workspace temporary --purpose persistent
expect_pass "$PREFLIGHT" g0 "${common[@]}" --workspace temporary --purpose test
missing_output="$($PREFLIGHT g5 "${common[@]}" --workspace persistent --deliverable missing.md 2>&1 || true)"
case "$missing_output" in *'PASS:'*) fail 'G5 failure must not emit PASS' ;; esac
case "$missing_output" in *'FAIL: missing permanent deliverable:'*) ;; *) fail 'expected missing deliverable evidence' ;; esac

printf 'change\n' >> "$TMP/repo/deliverable.md"
dirty_output="$($PREFLIGHT g0 "${common[@]}" --workspace persistent)"
case "$dirty_output" in *'worktree=dirty'*) ;; *) fail 'expected dirty worktree evidence' ;; esac
expect_fail "$PREFLIGHT" g0 "${common[@]}" --workspace persistent --worktree-policy clean

printf 'PASS: SF-03 preflight scenarios\n'
