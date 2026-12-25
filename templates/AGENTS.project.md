# Project Adapter

Complete this file in the consuming project. It supplements the universal `AGENTS.md`; do not copy the universal rules here.

## Project identity and context

- Name:
- Purpose:
- Repository location:
- Repository identity check (root, remote, branch/upstream):
- Default workspace and exceptional worktree authorization:
- Deterministic preflight command: (must accept `g0` and `g5`, with adapter-supplied values; include the expected upstream)
- Expected repository root/remote/branch/upstream:
- Workspace policy: persistent by default; temporary only for tests or explicit authorization
- Permanent G5 deliverables: (paths passed to the `g5` invocation)
- Product or service context:

## Stack and architecture

- Languages and frameworks:
- Runtime and persistence:
- Architecture and important boundaries:
- Authentication, authorization and sensitive data:

## Repository organization

- Application paths:
- Test paths:
- Configuration and infrastructure paths:
- Documentation paths:

## Knowledge and code understanding

- Project-private wiki root and identity:
- Permitted Engineering / Agentic Engineering knowledge:
- Wiki permissions and export boundaries:
- Graphify command and scan scope:
- Knowledge sources that are authoritative over generated memory:
- Fallback when Graphify or LLM Wiki is unavailable:
- Allowed transversal topics for this project: `engineering`, `agentic-engineering`
- Denied topics: project-private topics and every unlisted topic; deny by default
- Wiki hub configuration: resolved from the user-local LLM Wiki config; do not commit an absolute path
- Wiki read permission: orchestrator only, targeted at G0, approximately 1,000 tokens maximum
- Wiki write permission: orchestrator after G5 human validation only
- Knowledge authorization limitation: workflow policy only; do not claim technical ACL enforcement
- Filesystem isolation contractually required for these missions: `true|false` (define scope)
- KM-02 technical status: `BLOCKED|ATTESTED` with linked independent evidence; never infer `ATTESTED`
- Persistent KM-02 residual-risk acceptance: `NOT_ACCEPTED|APPROVED`
- KM-02 acceptance reference/version, approver, approval date, mission scope and security conditions: (record only after explicit human approval)
- Reuse this acceptance only while its scope and security conditions still match; a significant change requires new human validation. It never overrides a contract requiring technical isolation.

## Development conventions

- Naming and formatting:
- API or contract conventions:
- Branch and review conventions:
- Required language for code and documentation:

## Validation commands

List safe, project-specific commands and when to use them:

- Unit tests:
- Integration or functional tests:
- Frontend tests:
- Linting and formatting:
- Build and packaging:
- Security and dependency checks:
- Pipeline-specific preflight commands and required gates:

The preflight command must verify Git root, repository identity, branch, the configured
upstream and
worktree state at G0, and the effective existence of every configured permanent
deliverable at G5. Its expected values come from this adapter; do not hard-code a
machine-specific path in the Factory core. A temporary workspace is valid only when
the adapter marks the purpose as `test` or passes explicit authorization. The reference
`scripts/sf-preflight.sh` requires Bash and Git and resolves existing paths with
`cd`/`pwd -P`, without relying on a platform-specific `realpath -e` option.

For pilot tasks, use [templates/task-metrics.md](task-metrics.md). Record measured values
only; justify every `N/A`. Use the current workspace by default; document and authorize
any exceptional worktree. Local divergence and modifications are assessed for
compatibility rather than rejected automatically.

## Environments and constraints

- Local and test environment requirements:
- Isolated data/services required for validation:
- Destructive operations that are forbidden or require approval:
- Secrets and external-system boundaries:

## CI and forge

- CI provider and configuration path:
- Required CI jobs:
- Forge (GitHub, GitLab, Bitbucket or other):
- Issue and pull/merge-request conventions:

## Optional Skills

List only Skills relevant to this project's stack or review needs. Keep their activation conditional.

## Software Factory activation

- Factory entry point: `.codex/skills/software-factory/SKILL.md`.
- Covered request types: Discovery, Audit, Recovery, Feature Development and Bug Resolution.
- Activation evidence and applicable gate statuses:
- Native delegation and workspace constraints:
- Native delegation evidence is mandatory for every required agent; the manifest is not by itself proof of execution.
- Required-agent list: initialize at G0, confirm at G1, version additions with justification, and require human validation for removals.

Invoke the factory skill before specialized skills or implementation for covered work. Keep
stack-specific commands and boundaries in this adapter; do not copy them into the universal
factory skill. Synchronize consumer projects deliberately by comparing the source commit/tag,
working-tree state and local diff, then preserving project-owned instructions and recording
the result.
