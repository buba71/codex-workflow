# codex-workflow

Reusable, stack-neutral and runtime-neutral Software Factory workflow for new and
existing software projects. The repository name reflects its initial Codex
packaging; the Core contracts do not depend on an LLM vendor, model provider,
agent runtime, programming stack or forge.

La version de référence publiée est v1.2.0. Elle sépare les artefacts opérationnels
de la Factory des livrables techniques des projets consommateurs. KM-02 reste
techniquement `BLOCKED` et non bloquant par défaut.

It provides seven bounded agent profiles, dynamic activation, planning and handoffs, G0–G5 gates, human authorization rules, and conventions for PRDs, user stories, technical plans and ADRs. It does not prescribe a programming language, framework, database, CI provider or forge.

`docs/pipelines.md` is the authoritative V1 reference and maintains exactly five
pipelines: Discovery, Audit, Recovery, Feature Development and Bug Resolution. The
workflow source is versioned by its Git commit/tag; consuming projects synchronize it
deliberately after reviewing the diff and recording compatibility.

## Contents

- `AGENTS.md` — universal operating rules and ownership matrix.
- `.codex/agents/` — Product Analyst, Planner, Software Architect, Backend, Frontend, QA and Reviewer.
- `docs/codex-workflow.md` — complexity levels, activation rules, gates and handoffs.
- `templates/AGENTS.project.md` — project-specific adapter template.
- `docs/pipelines.md` — V1 production pipelines, activation and learning loop.
- `CHANGELOG.md` — release history for v1.1.0, v1.1.1 and v1.2.0.
- `docs/roadmap.md` — release readiness and deferred work.
- `docs/knowledge-management.md` — isolated knowledge spaces, targeted retrieval and authorized capture.
- `templates/task-metrics.md` — lightweight task measurement template.
- `scripts/sf-preflight.sh` — deterministic, adapter-configured G0/G5 checks.
- `tests/test-sf-preflight.sh` — conforming and non-conforming preflight scenarios.
- `scripts/sf-agent-gate.sh` and `tests/test-sf-agent-gate.sh` — activation and G5 evidence validation.
- `scripts/km03-capitalization.py` and `tests/test-km03-capitalization.sh` — local supervised knowledge candidates.
- `scripts/runtime-contract.sh` and `tests/test-runtime-contract.sh` — runtime-neutral capability contract.
- `scripts/runtime-attestation.sh` and `tests/test-runtime-attestation.sh` — external collection and isolation evidence.
- `contracts/knowledge-loop-v1.md` and `scripts/knowledge-loop-check.sh` — deterministic integration contract for Wiki, routing, conditional Graphify, KM-03 and metrics.

## Install in a new project

1. Select the Factory release tag and record both it and its full Git commit in
   the project adapter.
2. Keep project instructions in the project's `AGENTS.md`; use
   `templates/AGENTS.project.md` only when creating a new adapter, and merge
   relevant adapter fields without overwriting existing project rules.
3. Use the runtime's existing skill and agent discovery for the pinned Factory.
   Keep a project-local skill entry point or agent profiles only when that
   runtime requires them. This repository defines no universal installation
   path or automatic installer; do not copy Factory scripts, contracts or
   internal workflow documentation into the project as mission state.
4. Configure stack, commands, technical documentation and security boundaries in
   the adapter. Set `Factory operational root` to a repository-relative path,
   default `.software-factory/`, and add one root-anchored ignore rule for it.
5. Verify the discovered release tag and commit, validate required profiles,
   check repository/workspace identity and run a safe, read-only walkthrough.

For projects using a Wiki, configure the LLM Wiki hub in the user-local
configuration and set the allowlisted topics in the project adapter. Keep hub
paths and credentials out of version control; the adapter template is
[`templates/AGENTS.project.md`](templates/AGENTS.project.md).

## Knowledge Loop, Wiki and KM-03

For covered repository work, the Software Factory skill is the entry point; it
selects the pipeline, roles and gates. At G0 the orchestrator makes one targeted,
read-only knowledge lookup. Engineering, architecture, quality and security
missions check the allowlisted `engineering` topic before G1. Every mission
records `CONSULTED`, `NO_MATCH` or `UNAVAILABLE` and gives activated agents only
relevant sourced context. An unavailable or empty Wiki is recorded truthfully;
repository sources remain available. LLM Wiki is an optional integration tool,
so manual skill invocation is not needed for each Factory mission when the
plugin is installed and available.

After G3/G4, an agent-identified reusable lesson is prepared locally as a
qualified, anonymized, deduplicated and sealed KM-03 candidate. If no reusable
lesson exists, the agent records a justified `NONE_JUSTIFIED`. Promotion to a
real Wiki requires final human G5 validation and a separate, topic-scoped write
authorization. Ordinary missions never write to a real Wiki.

KM-02 remains technically `BLOCKED` and is non-blocking by default. No project
risk-acceptance record is required. A mission explicitly requiring
`filesystem_isolation` remains blocked until that capability is effectively
attested. This workflow policy is not filesystem isolation. Graphify remains an
optional tool; neither Graphify nor LLM Wiki replaces source files, tests,
human validation, the seven agents or gates G0–G5. See
[`docs/knowledge-management.md`](docs/knowledge-management.md) and
[`docs/pipelines.md`](docs/pipelines.md) for the full contracts and limits.

## Capability status

| State | Current boundary |
| --- | --- |
| Implemented | Seven bounded profiles, five V1 pipelines, G0–G5 rules, runtime-neutral contracts, KM-03 local capitalization and CI validation. |
| Tested | Bash/Python syntax, contract rejection paths, generic isolated runtime attestation, knowledge-loop fixtures, Markdown links and secret scanning. |
| Operational conditionally | `filesystem_isolation` is available only when the selected runtime or its infrastructure supplies a matching black-box attestation. KM-02 remains technically `BLOCKED` but is non-blocking by default; missions explicitly requiring isolation remain blocked without attestation. Graphify and LLM Wiki remain optional tools. |
| Not demonstrated | Filesystem isolation inherited by a native provider-specific sub-agent and cryptographic authenticity of an external runtime. |

## Adapt or migrate an existing project

For migration from v1.1.1:

1. Preserve existing project instructions, `docs/plans/`, and historical
   `docs/evidence/` without moving or rewriting them.
2. Record the Factory release tag and full commit. Verify the Factory checkout
   is at that tag and that `git rev-parse HEAD` matches the recorded commit.
3. Add `Factory operational root: .software-factory/` to the project adapter and
   add one root-anchored `/.software-factory/` ignore rule.
4. Configure the runtime's existing discovery mechanism for the pinned Factory.
   Retain only the project-local skill entry point or agent profiles that this
   runtime requires; do not remove them until external discovery is tested.
5. Route new Factory mission plans, manifests, gate proofs, Knowledge Loop
   receipts, delegation results, handoffs and runtime artifacts to
   `.software-factory/missions/<task-id>/`.
6. Keep project plans, test reports, ADRs and user-facing technical
   documentation in the project's normal versioned paths, then run the
   applicable profile and gate checks before using the integration.

## Updating the workflow

Treat this project as the source of reference. Update a consuming project's workflow deliberately after reviewing the diff, preserving local instructions and re-running its profile, permission and validation checks. Do not use an automatic installer or overwrite existing files.
Record the consumed source commit/tag in the project adapter or task metrics. Synchronization is explicit and reviewable; it does not overwrite local instructions automatically.

## Scope

This repository contains workflow documentation, agent profiles, deterministic
validators, local evidence fixtures and their tests. It has no application code,
dependency manifest or deployment configuration; it does contain a GitHub Actions
CI validation pipeline. SF-04 is runtime-
neutral and demonstrated with a generic isolated fixture; KM-02 native isolation
is not demonstrated and remains `BLOCKED`, without blocking missions that do not
explicitly require it. No commit,
push, deployment or release publication is implied.
