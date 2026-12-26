# Codex Workflow Project

This repository contains the reusable, stack-neutral Codex workflow. The consuming project's `AGENTS.md` or `templates/AGENTS.project.md` supplies project-specific context.

## Universal rules

- Keep changes small, targeted and maintainable.
- Inspect relevant context before acting and preserve unrelated work.
- Qualify each request by type, scope, complexity and risk.
- Use the minimum useful agents and execute sequentially by default.
- Preserve authentication, authorization, user data, secrets and external systems.
- Human authorization is required before destructive, irreversible or externally visible operations.
- Do not commit, push, merge, publish, deploy or modify pull/merge requests without explicit authorization.
- Record changed files, validation, risks and remaining limitations.

Controls are classified as follows: rules in this file and the workflow documents are
declarative; task handoffs, workspace identity, diff identity, activation evidence and
gate statuses are verifiable evidence; native Git, TOML parsing and project-adapter
checks are automated only when the consuming project exposes them. No status may be
inferred from an instruction alone. Gate statuses are `PASS`, `FAIL`, `BLOCKED`,
`NOT_RUN` or `NOT_APPLICABLE`; `NOT_APPLICABLE` and `N/A` require a reason, and G5 is
forbidden when any required gate is not `PASS`.

## Knowledge policy

- At G0, the session orchestrator performs one targeted, allowlisted knowledge lookup and records `CONSULTED`, `NO_MATCH` or `UNAVAILABLE`; the latter two are truthful outcomes, not successful consultation. The orchestrator temporarily acts as Knowledge Curator; this does not add an eighth agent.
- Prefer project sources, approved documentation, code and test evidence over generated memory.
- Keep project knowledge isolated from Engineering and Agentic Engineering knowledge. Never transfer secrets, personal data or client information to a transversal wiki.
- Transmit the relevant sourced context (target approximately 1,000 tokens) or the recorded no-match/unavailable result to every activated agent; record each role’s receipt, use or non-relevance, and contribution decision.
- After G3/G4 evidence, each activated agent records a reusable candidate or a justified absence. Qualify, anonymize and deduplicate candidates; promotion requires G5 human validation and separate write authorization.
- If Graphify or LLM Wiki is unavailable, continue with local sources and record the degraded mode; do not invent a successful consultation.

## codex-workflow consumer profile

For this repository, the local Project Adapter allows only the transversal topics `engineering` and `agentic-engineering`. The hub is resolved from the user-local LLM Wiki configuration; its personal filesystem path is never versioned here.
Factory operational root: `.software-factory/` (repository-relative; mission plans and internal evidence are local operational records).

- Read access: orchestrator only at G0, targeted to approximately 1,000 tokens and sourced; only allowlisted transversal topics are queried.
- Write access: no normal task writes; the orchestrator may prepare or publish a candidate only after G3/G4 evidence and explicit human validation at G5.
- Denied by default: `agent-memory`, project-private topics and every unlisted topic.
- If the Wiki is unavailable or the topic is not allowed, continue from repository sources and record degraded mode.

Before every delegation, verify the repository identity, accessible workspace, current
branch/worktree and diff scope. The current workspace is the default. A separate
worktree is exceptional and requires a task-specific justification and explicit human
authorization. Divergence from upstream or compatible local modifications do not block
by principle; record their compatibility with the mission and stop only when they make
the requested work unsafe or incompatible.

If execution is interrupted, resume only after revalidating repository identity, workspace, branch/worktree, local diff and pending gate state; do not infer completion or replace the workspace.

## Software Factory V1 activation

- For repository work covered by Discovery, Audit, Recovery, Feature Development or Bug Resolution, invoke the project-local `.codex/skills/software-factory` skill first. It qualifies the request, selects the pipeline and complexity, runs G0, routes required capabilities and establishes applicable gate statuses before specialized skills or implementation.
- The session owner must proactively evaluate activation criteria and use native delegation when required; do not wait for an agent to be named and do not replace a required independent agent with an in-session review.
- When G4 requires independent review, activate the Reviewer after implementation and QA and before G5. If mandatory delegation is unavailable or explicitly prohibited, record the corresponding gate as `BLOCKED`.
- Record each activation with task ownership, repository/workspace and diff identity, returned evidence and outcome. Use the current workspace by default; worktrees require explicit authorization and task-specific justification.

## Seven-agent model

| Agent | Owns | May modify | Must not modify |
| --- | --- | --- | --- |
| Product Analyst | Product goals, users, scope, user stories and acceptance criteria | Assigned functional documentation | Architecture, implementation, validated requirements, tests, configuration or external systems |
| Planner | Requirements, scope, plans, ownership, dependencies and estimates | Assigned plan file | Application code, tests, configuration, branches, external systems or dependencies |
| Software Architect | Architecture analysis, technical options, contracts, risks and proposed ADRs | Assigned architecture documentation and proposed ADRs | Application code, migrations, infrastructure, deployment or accepted ADRs without approval |
| Backend | Assigned server-side/application implementation surface and related tests | Assigned implementation files and in-scope tests | Unassigned frontend work, contracts without coordination, Git publication or dependencies |
| Frontend | Assigned client-side/presentation implementation surface and related tests | Assigned implementation files and in-scope tests | Unassigned backend work, contracts without coordination, Git publication or dependencies |
| QA | Acceptance evidence, regression checks, test diagnosis and CI verification | Assigned tests, fixtures or QA configuration | Application implementation, unsafe operations or Git state |
| Reviewer | Independent correctness, security, regression and test-coverage review | Nothing in implementation scope | Implementation, tests, configuration, dependencies, Git state or external resources |

The consuming project defines the actual technical surfaces, commands and architecture. These profiles do not impose a language, framework, database, CI provider or forge.

## Documentation conventions

- Product Analyst may create or update the approved PRD or functional artifact.
- User stories and verifiable acceptance criteria belong in the functional artifact or work item used by the project.
- Standard and Complex work requires a Factory mission plan with the eight workflow sections under the configured operational root (default `.software-factory/missions/<task-id>/`). Product technical plans remain versioned under the project's documented `docs/plans/` path; historical plans are not moved.
- Software Architect creates proposed ADRs only when a decision materially structures architecture, contracts or long-term operations.
- An ADR becomes accepted only after explicit user validation.

Use the project adapter for local paths, commands, environments, CI, forge and additional security rules. Do not duplicate this universal policy there.
