# KM-03 Supervised Capitalization Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** Build a runtime-neutral local-only KM-03 candidate preparation flow with explicit source authorization, confidentiality controls, human validation, lint, and checkpoints.

**Architecture:** One standard-library Python CLI/library reads a line-oriented source manifest and markdown candidate blocks, writes only a local candidate directory, and never invokes Wiki/network APIs. Validation, lint, and checkpoint are explicit subcommands over that directory.

**Tech Stack:** Python 3 standard library, shell integration tests, existing SF-03/runtime-neutral contracts.

**Spec:** `docs/superpowers/specs/2026-12-10-km-03-supervised-capitalization-design.md`

## Global Constraints

- explicit authorized sources only;
- no automatic publication;
- no direct unattested client Wiki access;
- no new orchestrator or abstraction;
- KM-02 and SF-04 remain `BLOCKED`;
- no commit or push.

## Review Focus

- Manifest authorization and path traversal: reject before reading.
- Symlink escape: reject resolved sources outside source root.
- Sensitive data: anonymize known personal/secret patterns and fail on residual markers.
- Duplicate candidates: stable normalized fingerprint must collapse duplicates.
- Validation/publication: pending or unapproved candidates cannot become publishable.

### Task 1: Red tests and fictional corpus

**Files:**
- Create: `tests/test-km03-capitalization.sh`

- [ ] Add positive and negative scenarios against a temporary fictional corpus, asserting exact exit status and output artifacts.
- [ ] Run the test before implementation and verify it fails because `scripts/km03-capitalization.py` is absent.

### Task 2: Local candidate preparation

**Files:**
- Create: `scripts/km03-capitalization.py`

- [ ] Implement `prepare`, `validate`, `lint`, and `checkpoint` using only the standard library.
- [ ] Enforce manifest authorization, `LOCAL_EXPORT` attestation, source-root containment after symlink resolution, and no network/Wiki calls.
- [ ] Extract `## Candidate:` blocks, preserve source/line/hash provenance, redact email/absolute paths/UUID/secret-like tokens, and deduplicate by normalized content.
- [ ] Keep candidates `PENDING` until explicit validation metadata is written.

### Task 3: Verification and evidence

**Files:**
- Modify: `docs/knowledge-management.md` only if the implemented command contract needs a concise KM-03 section.
- Create: `docs/evidence/km-03/2026-12-10-supervised-capitalization.md`

- [ ] Run KM-03 positive/negative tests, shell syntax checks, runtime-contract tests, SF-03 tests, and existing SF agent-gate tests.
- [ ] Inspect diff/status and record limitations, especially the non-ACL nature of local path checks.
- [ ] Run no commit, push, publication, or client Wiki command.
