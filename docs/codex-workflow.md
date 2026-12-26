# Codex Workflow

This is the universal operating model for change-driven work. The consuming project supplies its stack, paths, commands, CI, forge and security constraints through a project adapter.

## Complexity levels

- **Simple** — concise plan, direct implementation or one specialist, focused validation, and review only when risk warrants it.
- **Standard** — complete plan, explicit ownership, relevant specialist work, QA evidence and proportional independent review.
- **Complex or sensitive** — complete plan, explicit file ownership and sequencing, dedicated QA, independent review, and human acceptance for security, authorization, data, dependency, API-contract, infrastructure or deployment changes.

Complexity may reduce ceremony, never safety.

## Qualification and activation

Classify the request as a new product, recovery of an existing system, or evolution/correction. Record affected technical areas and security, data, architecture, regression and deployment risks.

Map the request to exactly one V1 pipeline: Discovery (need or idea), Audit (existing-project assessment), Recovery (unstable project), Feature Development (validated evolution) or Bug Resolution (reproducible defect).

Use the minimum capability that covers the work:

- Product Analyst clarifies goals, users, functional scope and acceptance criteria when needed, especially for a new product.
- Planner is activated when requirements, ownership, dependencies or acceptance criteria need clarification, and for Standard or Complex work.
- Software Architect is activated for recovery analysis or structural decisions involving boundaries, contracts, integrations, dependencies or ADRs.
- Backend and Frontend are activated only for their assigned implementation surfaces.
- QA is activated when several acceptance criteria, layers, regressions or sensitive behavior require evidence.
- Reviewer is activated for API, security, data, dependency, architecture or other risk that merits independent review.

Sequence agents by default. Parallel execution or worktrees require explicit human approval and genuinely independent scopes. Do not activate an agent for a redundant status report.

The session orchestrator owns the knowledge loop as Knowledge Curator; it does not add an eighth agent. At G0 it records one targeted lookup against the project’s allowlisted knowledge topics as `CONSULTED`, `NO_MATCH` or `UNAVAILABLE`. It transmits only relevant sourced context (target approximately 1,000 tokens), or the truthful no-match/unavailable result, to each activated agent. Each role records receipt, use or non-relevance, and whether it produced a candidate or has no reusable knowledge to contribute. Agents do not repeat the same lookup. Graphify is never an execution authority: agents verify its result in source files, approved documentation, contracts and tests. If a source is absent, stale or unavailable, record degraded mode and continue with local evidence; never record a successful consultation that did not happen.

Product Analyst precedes Planner when product clarification is needed. Software Architect may precede Planner for recovery or architecture analysis. A simple correction does not activate either systematically.

Every delegation records the task ID, repository root, current workspace/worktree,
branch/upstream and diff identity, selected pipeline, activation reason and applicable
gate. The receiving agent confirms that the workspace is accessible and reports
`PASS`, `FAIL`, `BLOCKED`, `NOT_RUN` or `NOT_APPLICABLE`; unavailable evidence is never
silently treated as success. The current workspace is the default. A worktree requires
explicit human authorization and a written task-specific justification. Existing local
changes and branch divergence are assessed for compatibility with the mission and are
non-blocking by principle when compatible.

For SF-01/SF-02, the orchestrator initializes the required-agent list at G0 and confirms
it at G1. Additions are versioned, justified and traced; removing an obligation requires
requalification and human validation, with no retroactive rewrite. A native delegation
record is mandatory for each required agent and preserves the identifier actually
supplied by the delegation mechanism. That identifier traces the operation; it is not
an authenticated runtime identity. Advanced runtime attestations are required only
when a mission explicitly requests the capability they prove. The deterministic
validator checks manifest consistency, scope identity, gate ownership, Reviewer
separation and G4 freshness; it cannot authenticate an external runtime. See
[the manifest contract](plans/sf-01-sf-02/manifest-contract.md).

If execution is interrupted, resume only after revalidating repository identity, workspace, branch/worktree, local diff and pending gate state; do not infer completion or replace the workspace.

## Gates

### G0 — Preflight

Confirm the requested outcome, exclusions, acceptance criteria, project adapter, applicable profile and optional Skill. Run the adapter's deterministic preflight command to verify the Git root, repository identity, accessible current workspace, branch, worktree, upstream and local changes. Refuse an unexpected repository. The current workspace is the default; a temporary workspace is allowed only for tests or explicit authorization. Run only the other environment checks required by the selected pipeline: source/read access for Discovery and Audit; relevant runtime, dependencies, services and validation commands for Recovery, Feature Development and Bug Resolution. Local changes and divergence are recorded as compatible or incompatible with the mission; they do not block by principle. Stop when identity, access or compatibility cannot be established, or when the environment is unsafe.

### G1 — Plan

Simple work uses a concise in-session mini-plan. Standard or Complex work requires a Factory mission plan under the configured operational root (default `.software-factory/missions/<task-id>/`) before implementation, with these eight sections. Operational state is local and ignored. Plans that describe the product itself remain under the consuming project's documented `docs/plans/` path; existing historical plans are not moved:

1. Context & Objective
2. Scope & Acceptance Criteria
3. Technical Approach
4. Implementation Tasks & Ownership
5. Execution Strategy
6. Validation Strategy
7. Risks & Decisions
8. Progress & Completion

The session owner verifies the plan before implementation. The plan is never created retroactively.

### G2 — Implementation

The assigned agent inspects existing conventions, changes only approved files, coordinates shared files/contracts, and runs focused project-adapter checks. No dependency, migration, branch, commit, push, merge or publication is implied.

### G3 — QA

QA maps acceptance criteria to observable evidence, runs safe relevant checks, separates application defects from environment blockers, and reports commands, outcomes, uncovered scenarios, blockers and side effects.

### G4 — Review

The Reviewer independently inspects the actual diff and relevant source. The review
evidence must include activation reason, the available delegation identifier, workspace
and diff identity, independence from implementation and QA ownership, applicable gate,
result and limitations. Do not label a delegation identifier as runtime authentication.
Findings are actionable and classified `BLOCKER`, `MAJOR` or `MINOR`, with exact
locations, impact and minimal fixes. Missing scope or independence evidence is
`BLOCKED`, not a pass. Owners address findings in scope and QA revalidates affected
behavior.

### Human acceptance

Operational authorization is required before destructive, irreversible or externally visible operations. Delivery acceptance is required after implementation, QA and review for sensitive boundaries. Neither approval may be inferred retroactively.

### G5 — Delivery and CI

G5 is forbidden until every required preceding gate is `PASS`; `FAIL`, `BLOCKED`,
`NOT_RUN` and unjustified `NOT_APPLICABLE` prevent delivery. Creating or updating a
commit, push, pull/merge request, merge or deployment requires explicit authorization.
When authorized, check the diff and staged files, state scope/validation/limitations,
verify relevant CI, and record remaining risks.

Before G5 can pass, the adapter's deterministic preflight must verify the effective existence of every configured deliverable in its permanent destination. After G3/G4 evidence, the orchestrator may prepare a knowledge-capture candidate containing provenance, scope, anonymization and deduplication checks. A sealed candidate remains local. Promotion to a project or transversal Wiki requires final human validation at G5 and separate, scoped write authorization; neither candidate preparation nor checkpoint sealing implies publication. If the Wiki is unavailable, continue from local sources and record the degraded outcome.

The SF-01/SF-02 validator checks each gate record before advancing and consolidates
those same records at G5. Missing native delegation proof for a required agent, an
orchestrator substitution for an independent Reviewer or implementation/QA owner,
absent or misbound gate proof, or a changed in-scope diff after G4 yields `BLOCKED` and never emits
`PASS: g5-technical`. G0 preflight/knowledge evidence and a Simple G1 mini-plan may
be recorded by the orchestrator because the workflow assigns those responsibilities
to it; they do not substitute for a required Planner, implementer, QA or Reviewer.
Only pipeline-permitted, justified `NOT_APPLICABLE` gates may use orchestrator
evidence. Collector attestations are accepted only for an isolated Reviewer and are
checked by `scripts/runtime-attestation.sh`.
Ordinary missions do not require authenticated runtime identity. An explicit request
for a capability such as `filesystem_isolation` still requires a matching runtime
result and verifiable attestation; a delegation ID or adapter declaration cannot
satisfy it. The validator emits `PASS: g5-technical` before human acceptance; only
`human_validation=APPROVED` permits `PASS: g5-final`. A G3 `BLOCKED` to `PASS` transition
retains its initial status and explicit transition evidence; it is not retroactive.

## Runtime abstraction

The Factory Core consumes the runtime-neutral records defined in
`contracts/runtime-contract.md` and validates them with
`scripts/runtime-contract.sh`. Runtime adapters translate native delegation,
workspace, approval and isolation mechanisms into those records. A declared
capability is not an attestation: mandatory capabilities must be present in both
`capabilities` and `capabilities_attested`, and filesystem isolation additionally
requires infrastructure evidence. Codex-specific mapping remains under
`adapters/codex/`; historical SF-01/SF-02 evidence stays valid.

## Product and architecture artifacts

Use the smallest appropriate artifact: PRD or functional document for product discovery, user stories and acceptance criteria for user-facing behavior, a versioned technical plan for Standard/Complex work, and a Proposed ADR only for material architectural decisions. Accepted ADRs require explicit user validation.

## Handoff format

```text
Status: ready | blocked | needs-review
Scope: files inspected or changed
Decisions: decisions and assumptions
Evidence: commands and results
Risks: unresolved risks or missing validation
Handoff: next owner and required action
```

See [pipelines.md](pipelines.md) for the V1 pipeline catalogue and [knowledge-management.md](knowledge-management.md) for retrieval, isolation and capture rules.
