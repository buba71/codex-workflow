# SF-01 / SF-02 Agent Activation Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add a deterministic, evidence-aware gate that blocks G5 when required-agent activation, native delegation, Reviewer independence, gate evidence, or the reviewed diff cannot be verified.

**Architecture:** Keep `scripts/sf-preflight.sh` unchanged for SF-03 and add a separate manifest validator that invokes the existing preflight contract before validating SF-01/SF-02 evidence. Use a minimal line-oriented manifest plus canonical Git snapshots so Bash/Git remain the only runtime dependencies. Documentation states which checks are technical and which remain declarative/runtime limitations.

**Tech Stack:** Bash, Git, shell integration tests, existing TOML agent profiles and Software Factory documentation.

**Spec:** `docs/superpowers/specs/2026-12-09-sf-01-sf-02-agent-activation-design.md`

## Global Constraints

- Preserve SF-03 behavior and all unrelated untracked files.
- Use the persistent workspace `/home/david/workspace/codex-workflow`; temporary directories are fixtures only.
- No commit, push, dependency installation or external publication.
- Native delegation evidence is mandatory; a self-declared manifest alone never proves execution.
- The task agent list is initialized at G0, confirmed at G1, versioned, and never changed retroactively.
- G5 is emitted only when every required gate is `PASS` and all required evidence is current.

## Review Focus

- A required role is omitted or duplicated: test rejection and no G5 pass.
- A native evidence record is missing, malformed, or references a different runtime identity: test `BLOCKED`.
- Reviewer identity equals orchestrator, implementation owner, or QA owner: test independence rejection.
- G4 diff snapshot differs from the current canonical in-scope snapshot: test stale-review rejection.
- Pre-existing out-of-scope files are dirty: test they do not alter the task fingerprint or get rewritten.

---

### Task 1: Define the manifest and evidence contract

**Files:**
- Modify: `docs/codex-workflow.md`
- Modify: `docs/pipelines.md`
- Modify: `templates/AGENTS.project.md`
- Modify: `templates/task-metrics.md`
- Create: `docs/plans/sf-01-sf-02/manifest-contract.md`

**Interfaces:**
- Produces the exact manifest fields, status vocabulary, evidence paths, scope rules, G0/G1 versioning rules and technical-vs-declarative limitation statement consumed by Tasks 2–5.

- [ ] **Step 1: Write the failing contract checks** for required fields, immutable task versions, native evidence requirement, Reviewer ownership separation and G5 prerequisite semantics.
- [ ] **Step 2: Run the focused checks** and confirm they fail because the contract is not yet documented/implemented.
- [ ] **Step 3: Document the line-oriented manifest and evidence contract** with examples for G0 initialization, G1 confirmation, G4 snapshot and G5 validation.
- [ ] **Step 4: Run documentation consistency checks** and confirm the contract is referenced from the workflow, adapter template and metrics template.

### Task 2: Implement deterministic scope and manifest validation

**Files:**
- Create: `scripts/sf-agent-gate.sh`
- Test: `tests/test-sf-agent-gate.sh`

**Interfaces:**
- Consumes: `g5`, `--manifest`, the SF-03 identity arguments, and an explicit in-scope path list.
- Produces: exit 0 plus `PASS: g5` only when all checks pass; otherwise non-zero plus `BLOCKED: <reason>` and never `PASS: g5`.

- [ ] **Step 1: Add failing shell scenarios** for missing required agents, duplicate identities, missing native evidence, orchestrator Reviewer, Reviewer overlap with implementation/QA, stale G4 fingerprint, missing gate proof, and an out-of-scope pre-existing file.
- [ ] **Step 2: Run `bash tests/test-sf-agent-gate.sh`** and verify each scenario fails for the expected missing validator behavior.
- [ ] **Step 3: Implement canonical scope fingerprinting** using Git status/diff/object IDs for only the explicit task scope, excluding declared pre-existing out-of-scope paths and manifest/evidence metadata.
- [ ] **Step 4: Implement strict manifest parsing and validation** for required roles, runtime IDs, mission, result, native evidence, ownership, gate statuses and G0/G1 version continuity.
- [ ] **Step 5: Chain SF-03 G0/G5 identity and deliverable checks** without changing `scripts/sf-preflight.sh`.
- [ ] **Step 6: Run the focused suite** and verify conforming and non-conforming scenarios.

### Task 3: Add regression and acceptance evidence

**Files:**
- Modify: `tests/test-sf-preflight.sh`
- Create: `tests/fixtures/sf-agent-gate/README.md`
- Create: `tests/fixtures/sf-agent-gate/*.manifest`

**Interfaces:**
- Consumes the validator contract from Task 2.
- Produces reproducible conforming/non-conforming fixtures while preserving every SF-03 scenario.

- [ ] **Step 1: Add a regression assertion** that the existing SF-03 suite remains green and that SF-03 output is unchanged for its existing scenarios.
- [ ] **Step 2: Add fixtures** for the four requested failures and one conforming manifest using native delegation evidence-shaped artifacts.
- [ ] **Step 3: Run both test scripts** and record exact counts and exit statuses.

### Task 4: Execute a real delegated workflow scenario

**Files:**
- Create: `docs/evidence/sf-01-sf-02/2026-12-09-real-subagents.md`

**Interfaces:**
- Consumes the native delegation runtime IDs and returned results from actual Planner, QA and independent Reviewer sub-agents.
- Produces an evidence record linking mission, runtime identity, workspace, task scope, result and reviewer independence.

- [ ] **Step 1: Revalidate repository identity, workspace, branch, upstream and current diff before each delegation.**
- [ ] **Step 2: Trigger the required Planner/implementation-or-analysis, QA and Reviewer sub-agents sequentially through native delegation.**
- [ ] **Step 3: Record each runtime ID, mission, evidence, result and gate outcome without treating the manifest alone as execution proof.**
- [ ] **Step 4: Run the validator against the real-scenario evidence and record any runtime limitations as `BLOCKED` or declarative-only, never as inferred PASS.**

### Task 5: Independent review and final verification

**Files:**
- Review only: actual diff and relevant source; no implementation edits.

- [ ] **Step 1: Have the independent Reviewer inspect the actual diff after QA and verify the G4 fingerprint.**
- [ ] **Step 2: Run the full validation commands:** `bash tests/test-sf-preflight.sh`, `bash tests/test-sf-agent-gate.sh`, `bash -n scripts/sf-preflight.sh scripts/sf-agent-gate.sh tests/test-sf-preflight.sh tests/test-sf-agent-gate.sh`.
- [ ] **Step 3: Re-run G0 and the SF-01/SF-02 G5 validator in the persistent repository and inspect `git status --short`.
- [ ] **Step 4: Report G0–G5 statuses, technical guarantees, declarative limitations, native sub-agent identities, changed files and remaining risks; do not commit or push.**

## Progress & Completion

- [ ] Design approved with the runtime-evidence, scope, G4 snapshot and versioning decisions.
- [ ] Contract documented.
- [ ] Validator and tests implemented.
- [ ] Real sub-agent evidence captured.
- [ ] QA and independent Reviewer completed.
- [ ] G5 remains pending human validation; no commit or push performed.

