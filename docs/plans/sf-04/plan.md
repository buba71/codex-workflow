# SF-04 Runtime Abstraction Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Introduce runtime-neutral execution, capability, result and isolation contracts with deterministic blocking, while keeping Codex-specific behavior behind a dedicated adapter.

**Architecture:** The Factory Core consumes line-oriented contracts validated by a Bash script. Portable role obligations and evidence fields are separate from `.codex` profiles. The Codex adapter documents the mapping to native Codex surfaces but does not alter or invoke the runtime.

**Tech Stack:** POSIX/Bash, plain text contracts, Git repository tests.

**Spec:** `docs/superpowers/specs/2026-12-10-sf-04-runtime-abstraction-design.md`

## Global Constraints

- No direct Factory Core dependency on Codex.
- No new orchestrator, second real adapter, runtime modification, commit or push.
- Infrastructure is responsible for effective security enforcement; declarations alone never prove compliance.
- Preserve historical SF-01/SF-02/SF-03 evidence and keep KM-02 `BLOCKED`.

## Review Focus

- Missing mandatory capability must return `BLOCKED`, never `PASS`; test with a generic runtime fixture.
- Declared but unattested filesystem isolation must return `BLOCKED`; test separately from missing capability.
- Attested isolation must accept only the requested roots and deny the client root; test with generic fixture values.
- Malformed or duplicate contract fields must fail deterministically; test parser rejection.
- Core contracts/tests must not contain Codex-specific identifiers; test with a repository search.

### Task 1: Runtime-neutral contract validator

**Files:**
- Create: `contracts/runtime-contract.md`
- Create: `scripts/runtime-contract.sh`
- Test: `tests/test-runtime-contract.sh`

**Interfaces:**
- Consumes line-oriented request/result/capability files.
- Produces `PASS: contract` or `BLOCKED: <reason>` with non-zero exit on invalid input.

- [x] Define required request/result fields and enum values in `contracts/runtime-contract.md`.
- [x] Write generic-runtime tests for valid, missing-capability, unattested-isolation, mismatched-roots and malformed fixtures.
- [x] Implement `validate-request`, `validate-result` and `require-capabilities` in `scripts/runtime-contract.sh` using Bash only.
- [x] Run the contract test and verify all generic cases pass.

### Task 2: Portable roles and evidence extension

**Files:**
- Create: `contracts/agent-roles.tsv`
- Create: `contracts/evidence-v2.md`
- Modify: `docs/plans/sf-01-sf-02/manifest-contract.md`
- Test: `tests/test-runtime-contract.sh`

**Interfaces:**
- Consumes the validator contract from Task 1.
- Produces portable role obligations and additive evidence fields.

- [x] Define role obligations without model, CLI or runtime names.
- [x] Document additive `runtime_kind`, `capabilities` and `isolation_attestation` fields.
- [x] Add a generic evidence fixture and validate it through the Core script.
- [x] Re-run the contract test.

### Task 3: Codex adapter boundary

**Files:**
- Create: `adapters/codex/README.md`
- Create: `adapters/codex/capabilities.example`

**Interfaces:**
- Consumes portable capabilities and evidence fields.
- Produces a documented mapping only; no Core script imports this adapter.

- [x] Document native delegation, sandbox and permission-profile mapping.
- [x] Mark KM-02 filesystem isolation as unavailable/unattested for current native `codex exec` sub-agents.
- [x] Ensure the adapter contains no new runtime implementation or security claim.

### Task 4: Regression and gate validation

**Files:**
- Modify: `docs/evidence/km-02/2026-12-10-isolation-technique.md` only if evidence wording needs the new contract.

- [x] Run `bash tests/test-runtime-contract.sh`.
- [x] Run `bash tests/test-sf-preflight.sh` and `bash tests/test-sf-agent-gate.sh`.
- [x] Run shell syntax checks on changed scripts/tests.
- [x] Confirm Core paths contain no Codex dependency and historical evidence remains unchanged.
- [x] Record G0–G5 status; G5 remains blocked without human validation and KM-02 remains blocked.

## Progress & Completion

- G0 `PASS`: repository identity and current workspace verified.
- G1 `PASS`: design and plan recorded before implementation.
- G2 `PASS`: contracts, validator, portable roles and Codex adapter boundary implemented.
- G3 `PASS`: contract and SF regression tests pass; shellcheck unavailable.
- G4 `BLOCKED`: independent reviewer found no remaining implementation defect after the root-match fix, but this session has no repository-verifiable runtime identity/independence artifact for the reviewer.
- G5 `BLOCKED`: no human validation, commit or push; KM-02 remains `BLOCKED` by design.
