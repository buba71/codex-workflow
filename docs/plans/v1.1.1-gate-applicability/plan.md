# Plan — v1.1.1 Gate Applicability

## 1. Context & Objective

- **Verified input:** on `fix/v1.1.1-gate-applicability`, based on
  `a7bc816e1dbd12fc0dc3bb402d270789b8d3e0a8` (v1.1.0),
  `docs/pipelines.md` permits an Audit with no modification to set G2 to
  `NOT_APPLICABLE` with a justification.
- **Defect:** `scripts/sf-agent-gate.sh` nevertheless requires `PASS` for every
  G0–G4 status and every gate proof result, so a conformant Audit cannot close
  G5.
- **Objective:** make G5 honor the already-defined G2 applicability rule without
  relaxing mandatory gates, evidence binding, scope fingerprinting, provenance,
  or human delivery validation.

## 2. Scope & Acceptance Criteria

In scope: the G5 validator and its contract tests; the authoritative pipeline and
skill wording needed to state the verifiable exception; `CHANGELOG.md` v1.1.1.

G5 may accept only `g2_status=NOT_APPLICABLE` for the Audit pipeline when the
declared reason is nonempty, the G2 proof is bound to the same mission and reports
the same non-applicability, and Git proves no in-scope implementation change. All
other gates remain `PASS`; Feature Development, Bug Resolution, Recovery, and any
Audit containing an in-scope modification require G2 `PASS`.

Out of scope: new pipelines/configuration/infrastructure, changes to KM-02,
KM-03, SF-04, Factory architecture, client projects/Wikis, and release, merge or
tag operations.

## 3. Technical Approach

Extend the existing manifest/evidence validation narrowly rather than adding a
policy engine. For G2 only, validate an explicit non-applicability reason in the
manifest and matching G2 native evidence; accept its `NOT_APPLICABLE` result only
when `pipeline=audit` and the validator's Git comparison finds no change in the
declared scope. Retain the current proof identity checks (task, pipeline, subject,
repository, remote, branch, upstream and workspace), source checks, G4 fingerprint
and final human-validation checks. Any missing/mismatched reason, non-Audit
pipeline, modified scope, missing proof, or inconsistent status stays `BLOCKED`.

Document this as an applicability exception, not as a successful implementation
gate or a weakening of G5.

## 4. Implementation Tasks & Ownership

| Task | Owner | Dependencies | Status |
| --- | --- | --- | --- |
| Add the narrow G2 applicability branch and preserve fail-closed defaults in `scripts/sf-agent-gate.sh` | Backend | Approved plan | Pending |
| Add positive and rejection fixtures to `tests/test-sf-agent-gate.sh` | QA | Validator behavior | Pending |
| Align `docs/pipelines.md`, `.codex/skills/software-factory/SKILL.md`, and `CHANGELOG.md` with the executable rule | Backend | Final validator semantics | Pending |
| Run focused and regression validation; record reproducible results | QA | Implementation/tests | Pending |
| Independently review correctness, security and regression risk | Reviewer | QA evidence and diff | Pending |

The Planner owns this plan only. No agent may alter historical evidence or publish
Git state without the separately granted authorization and passing gates.

## 5. Execution Strategy

1. Preserve the current normal path: an implementation mission with G2 `PASS`
   must remain accepted.
2. Add the G2-only Audit exception with a required, checkable reason and a
   zero-in-scope-diff condition evaluated from the repository, not asserted by a
   manifest alone.
3. Require the native G2 proof to carry the corresponding result and reason, then
   keep the existing provenance, binding and fingerprint checks intact.
4. Update only the normative wording needed to describe the exception and add the
   v1.1.1 changelog entry.
5. Stop on any unexpected acceptance of a required G2, stale/misbound proof, or
   scope modification; do not substitute an alternative policy.

## 6. Validation Strategy

Run Bash syntax checks, `bash tests/test-sf-agent-gate.sh`, affected documentation
link/format checks, `git diff --check`, and the applicable Factory preflight/gates.
The gate test must cover:

1. Feature/implementation mission with G2 `PASS` — accepted.
2. Audit with no in-scope modification, justified G2 `NOT_APPLICABLE`, and
   matching native evidence — accepted.
3. Implementation-required pipeline with G2 `NOT_APPLICABLE` — blocked.
4. Audit G2 `NOT_APPLICABLE` without a reason or with evidence/manifest reason
   mismatch — blocked.
5. Audit declaring non-applicability while its in-scope Git diff is nonempty, or
   with misbound/incoherent evidence — blocked.

QA records deterministic command output and the Reviewer independently inspects
the final diff. G5 remains `READY` technically only after required preceding gates
pass or the single verified G2 exception applies; final G5 remains pending human
validation until explicitly approved.

## 7. Risks & Decisions

- **Decision:** reuse the existing Audit rule; do not generalize `NOT_APPLICABLE`
  to arbitrary gates or pipelines.
- **Security risk:** a self-declared status could bypass implementation review.
  **Mitigation:** require reason/evidence agreement and independently computed
  empty scope diff; otherwise fail closed.
- **Data-integrity risk:** accepting an old or foreign proof. **Mitigation:**
  preserve existing binding, provenance, identity and fingerprint verification.
- **Compatibility risk:** existing v1.1.0 manifests with G2 `PASS` must remain
  valid; no historical manifest is rewritten.
- **Uncertainty:** the precise field spelling follows the validator's existing
  manifest conventions and will be fixed in implementation with tests; it must
  not create a separate configuration system.

Estimated scope: implementation and targeted tests 1–2 hours; QA/review 30–60
minutes; human delivery validation, CI availability and publication are external
dependencies. No optional work is planned.

## 8. Progress & Completion

- **G0:** PASS — repository identity/preflight and targeted allowlisted knowledge
  lookup completed; Engineering returned `NO_MATCH`, while the consulted Agentic
  Engineering guidance is advisory and the repository contracts are authoritative.
- **G1:** this versioned plan is ready for implementation after human plan
  validation.
- **G2–G4:** NOT_RUN.
- **G5:** NOT_RUN; it cannot be final until implementation, QA, independent review
  and a separate human validation succeed.

Completion requires the five validation scenarios, no unrelated diff, independent
review with no unresolved blocking finding, and the authorized commit/push/PR.

---

## Finalization addendum — pipeline/provenance coherence

This addendum supersedes only the earlier finalization assumptions. It preserves the
existing narrow Audit G2 correction and does not rewrite historical evidence.

### Contract-derived matrix

| Pipeline | G0 | G1 | G2 | G3 | G4 | G5 |
| --- | --- | --- | --- | --- | --- | --- |
| Discovery | Orchestrator preflight/knowledge receipt, `PASS` | Planner for Standard/Complex; orchestrator mini-plan for Simple, `PASS` | `NOT_APPLICABLE` when no implementation is required | `NOT_APPLICABLE` when no QA is required | `NOT_APPLICABLE` when independent review is not required | Orchestrator validation + human acceptance |
| Audit | Orchestrator, `PASS` | Planner/Architect plan, `PASS` | `NOT_APPLICABLE` only with justified unchanged scope | QA, `PASS` | independent Reviewer, `PASS` | Orchestrator + human acceptance |
| Recovery | Orchestrator, `PASS` | Planner/Architect plan, `PASS` | `PASS` if recovery changes implementation; otherwise justified `NOT_APPLICABLE` | QA, `PASS` | independent Reviewer, `PASS` | Orchestrator + human acceptance |
| Feature Development | Orchestrator, `PASS` | Planner when required by complexity, otherwise documented mini-plan, `PASS` | implementer, `PASS` | QA, `PASS` | independent Reviewer `PASS` when risk requires it; otherwise justified `NOT_APPLICABLE` | Orchestrator + human acceptance |
| Bug Resolution | Orchestrator, `PASS` | Planner when required by complexity, otherwise documented mini-plan, `PASS` | implementer, `PASS` | QA, `PASS` | independent Reviewer `PASS` when risk requires it; otherwise justified `NOT_APPLICABLE` | Orchestrator + human acceptance |

| Gate | Contract owner | Evidence permitted at G5 | Evidence that must remain prohibited |
| --- | --- | --- | --- |
| G0 | Orchestrator | deterministic preflight output plus orchestrator knowledge-loop receipt, each bound to task, pipeline, repository, branch, upstream, workspace and outcome | a fabricated native-agent delegation |
| G1 | Planner, except documented Simple mini-plan | native Planner record when Planner is required; otherwise orchestrator mini-plan record | orchestrator substitution when Planner is required |
| G2 | Backend/Frontend for an implementation; orchestrator for a contract-permitted N/A | native implementer record; or matching orchestrator N/A record including reason and scope state | N/A for any changed implementation scope |
| G3 | QA when required; orchestrator for a contract-permitted N/A | native QA record, or matching orchestrator N/A record | N/A where pipeline/path requires QA |
| G4 | independent Reviewer when required; orchestrator for a contract-permitted N/A | native Reviewer record or existing verified collector attestation; matching orchestrator N/A record | orchestrator standing in for an independent Reviewer |
| G5 | Orchestrator | deterministic validator and deliverable-preflight result; separate human validation | delivery or publication without human authorization |

### Confirmed blockers and minimal correction

1. The validator accepts `source=native-delegation` for every G0–G4 proof, while
   G0 is explicitly performed by the orchestrator. It must accept a distinct,
   identity-bound deterministic/orchestrator source for G0.
2. The validator requires every G0–G4 status to be `PASS` and always requires a
   Reviewer. This rejects Discovery's documented G2–G4 N/A path and a
   risk-proportional G4 N/A path for Feature Development/Bug Resolution.
3. Recovery is declared G0–G5 while its habitual role set does not include an
   implementer. Its G2 must be `PASS` when recovery changes implementation and
   otherwise be the same tightly checked no-change N/A path; it cannot be silently
   skipped.

Implement one static pipeline/gate applicability and owner mapping inside the
existing validator. This is a contract validation table, not a new pipeline or
configuration system. A non-applicable gate must have a nonempty reason, be declared
by the G1 plan with the same reason, and have a proof from its declared coordinator.
The existing Audit G2 rule remains stronger: matching
reason/evidence, `scope_change=NONE`, and no tracked, untracked or ignored change
inside scope. All gates not specifically permitted by this table remain `PASS` and
retain their current binding, provenance, transition, fingerprint, deliverable and
human-acceptance checks.

### Final validation additions

Add end-to-end manifest fixtures for: Discovery with permitted G2–G4 N/A; Audit
without implementation; Recovery both with implementation and diagnostic-only;
Feature Development and Bug Resolution with required review and with a justified
low-risk G4 N/A. Each positive fixture must be paired with refusal of a required
gate marked N/A, invalid evidence source, missing reason, foreign mission binding,
or stale G4 fingerprint. The existing implementation path and Audit changed-scope
refusal remain regression cases.

The tests model record shapes only. They do not constitute native execution evidence
for this mission. QA must distinguish deterministic contract coverage from actual
native-agent work, and the final Reviewer must inspect the new final diff.

### Continuation status — pipeline/provenance coherence

This status records the continuation work in this conversation. It does not
reassign or rewrite the earlier mission's evidence.

- **G0:** PASS — current branch, upstream, worktree scope and Factory preflight
  verified. This continuation consulted the allowlisted Engineering article
  `layered-validation-for-agent-authored-bash-and-python-scripts.md` before G1;
  its advisory guidance was sent to the Planner. The earlier G0 record above
  belongs to the preceding mission and remains unchanged (`engineering=NO_MATCH`,
  Agentic Engineering guidance consulted).
- **G1:** PASS — this addendum records the contract-derived pipeline/gate matrix
  and acceptance cases before the implementation changes.
- **G2:** PASS — validator, contract tests, relevant regression fixture and
  contract documentation updated within the existing architecture.
- **G3:** PASS — targeted gate and regression suites pass; see final QA handoff.
- **G4:** PASS — independent Reviewer inspected the final diff after QA and
  reported no findings.
- **G5:** contract E2E fixtures pass the technical validator across the pipeline
  matrix. Actual mission delivery G5 was not run: this work has no durable native
  execution dossier with authenticated runtime identities, and final human
  delivery validation is not requested here.

---

## Governance simplification addendum — 2026-12-26

This addendum defines a new, bounded Feature Development mission. It preserves the
earlier applicability correction, local work and historical evidence; it does not
claim completion of this new mission from the previous records.

### 1. Context & Objective

The existing validator correctly binds fields and fingerprints, but treats a
runtime-provided identifier as though it were necessarily authenticated. Native
delegations can reliably provide a delegation/task/session identifier without an
infrastructure attestation. This makes ordinary missions impracticable while adding
no demonstrated security property. The objective is to retain truthful operational
traceability and require advanced runtime attestation only when the mission explicitly
requires the capability it proves (for example filesystem isolation).

G0 preflight passed for the dedicated dirty workspace. The orchestrator consulted
the allowlisted Engineering article `layered-validation-for-agent-authored-bash-and-
python-scripts.md`; its advice to separate parser, behaviour and rejection checks is
advisory. Repository contracts and tests remain authoritative.

### 2. Scope & Acceptance Criteria

In scope: the existing manifest/evidence contract, G5 validator, Knowledge Loop v2
receipts, targeted documentation and contract tests. A record must distinguish a
non-authenticated `delegation_id` (or runtime-supplied execution identifier) from an
`authenticated_runtime_id` backed by an attestation. Ordinary missions close with
authentic, bound operational records; missions that explicitly request an attested
capability remain `BLOCKED` unless the corresponding external evidence verifies it.

Each gate must emit its own evidence before the next gate, G5 must only consolidate
that evidence, and resume must recheck repository/workspace identity, scope fingerprint,
mission binding and evidence freshness. Preserve Knowledge Loop v2 consultation,
receipt and candidate-or-`NONE_JUSTIFIED` decisions while reducing duplicate receipts.
All five pipeline families must have positive and refusal contract coverage. One real
mission must use native Planner, implementation, QA and Reviewer delegations and reach
technical G5 PASS from evidence collected during this mission. No Wiki write, Git
publication, new dependency, pipeline, infrastructure or runtime-specific architecture
is in scope.

### 3. Technical Approach

Evolve the line-oriented manifest rather than add a service or policy engine. Keep the
existing task, pipeline, mission, role, branch, upstream, workspace and diff bindings.
Replace the overloaded runtime-identity requirement in ordinary native-delegation
proofs with a required `delegation_id` and optional declared runtime execution ID;
document that neither authenticates a runtime. Add a single mission capability field
that turns attestation verification on only for explicitly required capabilities.
`runtime-attestation.sh` and collector checks remain the authority for such a request;
their successful result is never inferred from missing evidence.

Use a compact per-gate proof record plus one manifest reference. The validator consumes
the already-written records in gate order and rejects an absent, foreign, stale or
scope-mismatched record. Knowledge receipts stay one entry per activated role and use
the same delegation identifier, avoiding a parallel identity assertion. Resume reuses
only records whose task/pipeline/workspace/scope fingerprint still match.

### 4. Implementation Tasks & Ownership

| Task | Owner | Dependencies | Status |
| --- | --- | --- | --- |
| Append this plan and retain authoritative applicability mapping | Planner | G0 | In progress |
| Check contract boundaries and minimum trustworthy claims | Software Architect | plan | Pending |
| Adapt validator and manifest contract; preserve explicit-attestation fail-closed path | Backend | architecture handoff | Pending |
| Add/adjust five-pipeline positive and rejection fixtures | QA | validator contract | Pending |
| Align workflow, pipeline, evidence and Knowledge Loop wording | Backend, coordinated with Planner | validator semantics | Pending |
| Execute the real native-agent mission incrementally and collect its records | Orchestrator with Planner, Backend, QA, Reviewer | implementation | Pending |
| Independently inspect final diff and evidence | Reviewer | G3 evidence | Pending |

No owner may rewrite an earlier proof or represent a collaboration task path as an
authenticated runtime identity.

### 5. Execution Strategy

1. Inspect the contracts, validator and existing tests together; record only confirmed
   redundancies and impossible requirements.
2. Have the Architect define the smallest vocabulary and condition under which an
   attestation is mandatory; do not alter the runtime contract to claim isolation.
3. Implement the contract and validator changes with the Backend, retaining the static
   five-pipeline applicability table and current fingerprint/preflight checks.
4. Let QA add deterministic fixtures and run targeted regression checks.
5. Start one bounded Feature Development qualification mission only after the
   implementation is stable. Record G0, plan, implementation, QA and independent
   review evidence as each occurs; use a real native delegation per required role.
6. Run G5 against those records, then stop before commit, push, merge or Wiki promotion.

### 6. Validation Strategy

Run Bash syntax checks, `tests/test-sf-agent-gate.sh`,
`tests/test-runtime-attestation.sh`, `tests/test-runtime-contract.sh`,
`tests/test-knowledge-loop.sh`, affected KM-03 tests and `git diff --check`.
The gate tests cover Discovery, Audit, Recovery, Feature Development and Bug Resolution:
ordinary paths with only operational delegation IDs; permitted N/A paths; missing or
misbound proofs; stale scope fingerprints; unsupported N/A; and an explicit
`filesystem_isolation` request without a valid attestation. The latter must block.

For the real mission, retain the raw native handoff/proof for each role, a compact
Knowledge Loop manifest with received/use/contribution decision, deterministic G0/G5
preflight output and the final exact scope fingerprint. Report deterministic fixture
coverage separately from native execution evidence.

### 7. Risks & Decisions

- **Decision:** an operational delegation identifier is traceability, not identity
  authentication. Documentation and output must say so.
- **Decision:** advanced attestation is conditional on an explicit mission capability;
  absence is `UNAVAILABLE`/`BLOCKED` for that capability, never PASS.
- **Risk:** simplifying fields could weaken cross-mission binding. **Mitigation:** retain
  immutable task/pipeline/role/mission/workspace/diff checks and reject stale records.
- **Risk:** resumed work could reuse proof for changed content. **Mitigation:** compare
  current fingerprint and gate-specific scope before acceptance.
- **Risk:** knowledge handling becomes ceremonial. **Mitigation:** one sourced lookup,
  one receipt and one capitalisation decision per activated role, with no real Wiki
  write in this mission.
- **Handoff decision:** the Wiki remains a source of reusable knowledge, not the
  canonical state store for an interrupted mission. Mission receipts and gate proofs
  stay in the local evidence dossier and can be reused only after identity, scope and
  freshness checks. This avoids publishing mutable or mission-sensitive state to a
  transversal Wiki; no Wiki write is part of this work.

Estimated implementation and focused tests: 2–4 hours. Native mission and review:
1–2 hours subject to delegation availability. Final publication and any Wiki promotion
remain out of scope and require separate human authorization.

### 8. Progress & Completion

- **G0:** PASS — deterministic preflight and targeted allowlisted consultation completed;
  the incremental G0 check re-ran preflight against this mission manifest.
- **G1:** PASS — the session owner verified the addendum and the Software Architect
  confirmed the minimum vocabulary and conditions: operational `delegation_id` is
  distinct from runtime attestation; a runtime request/result is required only for an
  explicitly required capability. The contract, five-pipeline matrix and acceptance
  cases are fixed before implementation.
- **G2:** PASS — Backend implemented the scoped validator and Knowledge Loop changes;
  the first real v2 G5 attempt exposed a deterministic-orchestrator G0 owner mismatch.
  Backend corrected that case and added a regression fixture; G0–G2 were then
  incrementally verified against current mission evidence.
- **G3:** PASS — QA ran the relevant contract, runtime, preflight and KM-03 suites, then
  reran the affected gate suite and syntax/diff checks after the G0 correction.
- **G4:** PASS — the Reviewer independently reviewed the corrected code, tests and docs
  with no findings; the final plan status update was also checked in the last review.
- **G5:** The first technical attempt was `BLOCKED` by the v2 G0 owner mismatch. After
  its correction and regression test, current-mission consolidation is `PASS:
  g5-technical`; see `docs/evidence/governance-simplification/g5-technical.txt`.
  `g5-final` remains pending human validation. No commit, push, merge or Wiki promotion
  is authorized by this plan.
