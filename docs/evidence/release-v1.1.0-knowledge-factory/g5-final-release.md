# Final G5 evidence — Software Factory v1.1.0

- Repository: `buba71/codex-workflow`
- Base: `0abe9bfe269512f6bf70a9c2582d007a480eba4d`
- Pull Request: #1, targeting `main`
- Version: `v1.1.0`
- Human validation and publication authorization: `APPROVED`, 2026-12-26
- Scope: merge PR #1, synchronize `main`, create/publish tag and release
- Status: `PASS` for publication, conditional on all final controls remaining green

This evidence supersedes the earlier G5 `BLOCKED` release decision. That decision
accurately described the earlier contract, which required a project-level KM-02
risk acceptance. The approved policy update removed that prerequisite while
preserving the technical `BLOCKED` status and the block for explicitly required
filesystem isolation.

## Gate evidence

- G0: `PASS`; repository, branch, upstream and workspace verified. The allowlisted
  Engineering topic lookup returned `NO_MATCH` because its index contained zero
  compiled articles; repository sources were used.
- G1: `PASS`; versioned plan includes the KM-02 policy addendum.
- G2: `PASS`; Knowledge Loop v2 defaults omitted `km02_requirement` to
  `NOT_REQUIRED`; no risk acceptance is required; explicit isolation requirements
  remain blocked without effective attestation.
- G3: `PASS`; all seven `tests/test-*.sh` suites, shell syntax, Python AST and
  `git diff --check` passed after the final README/changelog edits. GitHub CI is
  rerun on the final PR head before merge.
- G4: `PASS`; independent Reviewer found no actionable findings on the policy
  change; the final README/changelog diff is also subject to independent review
  and CI before merge.
- G5: `PASS`; the user explicitly validated the changes and authorized merge,
  tag and release, subject to successful final controls.

## Status boundaries

- KM-02 remains technically `BLOCKED`; no filesystem-isolation PASS is claimed.
- SF-04 remains `BLOCKED`; KM-01 was not re-evaluated.
- KM-03 and Knowledge Loop v2 passed their local regression suites.
- No real Wiki or consuming project was modified.
