---
name: software-factory
description: Use as the mandatory entry point for repository work that fits the Software Factory V1 Discovery, Audit, Recovery, Feature Development or Bug Resolution pipelines; qualify the task, run G0, route required capabilities, and track applicable gates before specialized skills or implementation.
---

# Software Factory V1 entry point

Use this skill before any covered repository task. It is stack-independent and delegates stack-specific inspection to the project adapter and specialized skills.

## 1. Qualify before acting

- Classify the request as Discovery, Audit, Recovery, Feature Development or Bug Resolution.
- Select Simple, Standard or Complex/Sensitive complexity from scope, risk and required evidence.
- State the objective, exclusions, affected surfaces, acceptance criteria, risks, selected pipeline and applicable gates.
- For a request outside these five pipelines, do not impose factory ceremony; follow the applicable project instructions.

## 2. Run G0 preflight

Run the deterministic preflight command exposed by the Project Adapter when available. It
must verify the Git root, repository identity, accessible workspace, branch/worktree,
upstream and local changes, and must fail on an unexpected repository. The current
workspace is the default; a temporary workspace is valid only for tests or with explicit
authorization and a task-specific justification. Use only the checks required by the
selected pipeline.

Record G0 as `PASS`, `FAIL`, `BLOCKED`, `NOT_RUN` or justified `NOT_APPLICABLE`. Never infer a gate result from instructions or intent.

At G0, the Knowledge Curator makes one targeted lookup against the project's
allowlisted knowledge topics and records `CONSULTED`, `NO_MATCH` or
`UNAVAILABLE`. For software engineering, architecture, quality or reusable
engineering-process work, consult the allowlisted `engineering` topic once
before G1. Transmit sourced relevant context or the truthful no-match/unavailable
outcome to each activated agent, and retain a receipt and contribution decision
for every role. A no-match or unavailable outcome is traceable degraded evidence,
not a successful consultation; neither removes the consultation decision from
the Knowledge Loop. Knowledge policy is not filesystem
isolation. KM-02 remains technically `BLOCKED`, but does not block by default.

After qualification and before the G0 lookup, load the project adapter's runtime
instructions. For the Codex adapter this means reading `adapters/codex/README.md`
and recording `adapter_instruction_load=LOADED` with bounded evidence before
the route is selected. Route a factual read-only lookup to the discovered
`wiki-query` skill;
reserve `wiki` for Wiki management workflows. If native skill selection cannot
be observed, record the documented adapter procedure and an explicit
`UNATTESTED` or `UNAVAILABLE` proof level; do not claim a native invocation.
If the mission or runtime request explicitly requires `filesystem_isolation`,
an unattested runtime remains blocked. No separate project risk acceptance is
required for missions that do not require that capability.

## 3. Route and delegate

- Select only the minimum useful capabilities from the pipeline catalogue and agent profiles.
- Proactively delegate mandatory roles through native delegation; do not replace a required independent agent with an in-session review.
- Sequence agents by default. Parallel agents and worktrees require explicit human approval.
- Record each activation, task ownership, identifier, workspace preflight, returned evidence and outcome.
- Load specialized skills only after qualification and only when their scope is relevant (for example `symfony-review`, `vue-review` or `graphify`).
- If mandatory delegation is unavailable or prohibited, mark the corresponding gate `BLOCKED`.

## 4. Execute and gate

Follow the existing procedures in [`docs/codex-workflow.md`](../../../docs/codex-workflow.md) and [`docs/pipelines.md`](../../../docs/pipelines.md); do not duplicate them here.

- G1 is required for Standard and Complex/Sensitive work; store the Factory mission plan under the configured Project Adapter `Factory operational root` (default `.software-factory/`). Technical plans that describe the product remain under the project's documented `docs/plans/` path. Historical v1.1.x plans remain valid where they are. Operational state is intentionally local/ignored and is not a product deliverable.
- G2 is limited to the assigned implementation surface.
- G3 maps acceptance criteria to reproducible evidence and separates environment blockers from defects.
- G4 is an independent review of the actual diff when required by risk or pipeline.
- G5 requires every required preceding gate to be `PASS`, requires the adapter's deterministic preflight to confirm every configured permanent deliverable exists, and requires human acceptance before delivery, publication or knowledge capture.

Use `N/A` only for unavailable metric measurements, with a reason. Use `NOT_APPLICABLE` only for gates that genuinely do not apply, with a reason. A candidate or sealed checkpoint never implies publication: promotion requires final G5 human validation and separate write authorization. Do not commit, push, publish or deploy without explicit authorization.

## 5. Handoff

Return the selected pipeline and complexity, scope, activated roles and identifiers, gate statuses, evidence, risks, limitations and next owner. Record `Graphify unavailable` or `Wiki unavailable` when those optional sources are not available. Keep Wiki consultation limited to the authorized transversal topics and never write Wiki content during ordinary execution.
