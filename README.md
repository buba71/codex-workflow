# codex-workflow

Reusable, stack-neutral Codex workflow for new and existing software projects.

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
- `docs/knowledge-management.md` — isolated knowledge spaces, targeted retrieval and authorized capture.
- `templates/task-metrics.md` — lightweight task measurement template.
- `scripts/sf-preflight.sh` — deterministic, adapter-configured G0/G5 checks.
- `tests/test-sf-preflight.sh` — conforming and non-conforming preflight scenarios.

## Install in a new project

1. Review this workflow and select the relevant profiles and optional Skills.
2. Copy `AGENTS.md`, `.codex/agents/` and `docs/codex-workflow.md` into the project.
3. Copy `templates/AGENTS.project.md` to the project's `AGENTS.md` only when no project instructions exist.
4. Fill the adapter with the project's stack, architecture, paths, commands, environments, CI, forge and security constraints.
5. If `AGENTS.md` already exists, merge only the adapter sections and preserve its business and technical instructions; do not overwrite it.
6. Validate the profiles, verify repository/workspace identity and run a safe, read-only workflow walkthrough before implementation.

## Optional knowledge capabilities

Graphify may be used for targeted code understanding and impact navigation. LLM Wiki may be used for project-private or transversal knowledge when its local permissions and source boundaries are configured. Neither tool replaces source files, tests, human validation, the seven agents or gates G0–G5. See [docs/knowledge-management.md](docs/knowledge-management.md) and [docs/pipelines.md](docs/pipelines.md).

## Adapt an existing project

Classify its current instructions into universal, stack-specific and project-specific rules. Keep existing business and technical conventions, add the universal workflow once, and place stack-specific commands in the project adapter. Add Skills only for relevant changed surfaces or review concerns.

## Updating the workflow

Treat this project as the source of reference. Update a consuming project's workflow deliberately after reviewing the diff, preserving local instructions and re-running its profile, permission and validation checks. Do not use an automatic installer or overwrite existing files.
Record the consumed source commit/tag in the project adapter or task metrics. Synchronization is explicit and reviewable; it does not overwrite local instructions automatically.

## Scope

This repository contains documentation and agent profiles only. It has no application code, dependency manifest, CI pipeline or deployment configuration. No commit, push, remote repository or project migration is implied by using it.
