# codex-workflow

Reusable, stack-neutral and runtime-neutral Software Factory workflow for new and
existing software projects. The repository name reflects its initial Codex
packaging; the Core contracts do not depend on an LLM vendor, model provider,
agent runtime, programming stack or forge.

La release de référence actuelle est v1.0.0. Le périmètre de travail v1.1.0
inclut SF-01 à SF-04 et KM-01 à KM-03 ; la validation humaine G5 reste une
décision de livraison distincte.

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
- `CHANGELOG.md` — release history and v1.1.0 scope.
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

1. Review this workflow and select the relevant profiles and optional Skills.
2. Copy `AGENTS.md`, `.codex/agents/` and `docs/codex-workflow.md` into the project.
3. Copy `templates/AGENTS.project.md` to the project's `AGENTS.md` only when no project instructions exist.
4. Fill the adapter with the project's stack, architecture, paths, commands, environments, CI, forge and security constraints.
5. If `AGENTS.md` already exists, merge only the adapter sections and preserve its business and technical instructions; do not overwrite it.
6. Validate the profiles, verify repository/workspace identity and run a safe, read-only workflow walkthrough before implementation.

## Optional knowledge capabilities

Graphify is optional and may support targeted code understanding and impact navigation. LLM Wiki is an optional integration tool, but the Knowledge Loop consultation decision is required at G0: the orchestrator records a sourced lookup, `NO_MATCH` or `UNAVAILABLE`. Engineering work consults the allowlisted Engineering topic once before G1 when the skill and configured Wiki are available. Neither tool replaces source files, tests, human validation, the seven agents or gates G0–G5. See [docs/knowledge-management.md](docs/knowledge-management.md) and [docs/pipelines.md](docs/pipelines.md).

## Capability status

| State | Current boundary |
| --- | --- |
| Implemented | Seven bounded profiles, five V1 pipelines, G0–G5 rules, runtime-neutral contracts, KM-03 local capitalization and CI validation. |
| Tested | Bash/Python syntax, contract rejection paths, generic isolated runtime attestation, knowledge-loop fixtures, Markdown links and secret scanning. |
| Operational conditionally | `filesystem_isolation` is available only when the selected runtime or its infrastructure supplies a matching black-box attestation. KM-02 remains technically `BLOCKED` but is non-blocking by default; missions explicitly requiring isolation remain blocked without attestation. Graphify and LLM Wiki remain optional tools. |
| Not demonstrated | Filesystem isolation inherited by a native provider-specific sub-agent, cryptographic authenticity of an external runtime, and final human G5 acceptance. |

## Adapt an existing project

Classify its current instructions into universal, stack-specific and project-specific rules. Keep existing business and technical conventions, add the universal workflow once, and place stack-specific commands in the project adapter. Add Skills only for relevant changed surfaces or review concerns.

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
