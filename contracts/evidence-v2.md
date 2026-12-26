# Portable runtime evidence v2

New evidence records may add these fields to the historical SF-01/SF-02 manifest;
existing records remain valid and are not rewritten.

## Factory operational artifacts

New manifest v2 missions may declare `operations_root=.software-factory` (or
another repository-relative adapter value). The root must be confined to the
repository and is reserved for mission plans, manifests, gate evidence,
Knowledge Loop receipts, handoffs and runtime artifacts. Technical project
deliverables remain outside this root. The root is an operational boundary, not
an access-control or filesystem-isolation guarantee.

Historical v1 and v1.1.x manifests without `operations_root` remain valid under
their existing paths and are not rewritten. A gate invocation that supplies an
operations root must reject absolute paths, traversal, repository root, symlink
escape and technical scope paths inside the operational root.

For new v2 missions that supply `operations_root`, the G0 proof references a
`status-baseline` snapshot and its SHA-256. Capture it with
`scripts/sf-agent-gate.sh status-baseline --repo ROOT --operations-root PATH`
before implementation. It records tracked worktree changes and nonignored
untracked files outside the operations root. G5 verifies the snapshot hash,
compares current state outside the operations root, and permits differences only
for paths declared in the technical scope; those paths are checked by the
ordinary G4/G5 content fingerprint. Missing or altered baselines block G5.
Operational files must be Git-ignored and none may be tracked. Historical v1.1.x
missions without an operational root retain their previous scope-check behavior.

```text
runtime_kind=<adapter identity>
runtime_id=<runtime execution identifier>
capabilities=<declared capabilities>
capabilities_attested=<capabilities proven by infrastructure>
isolation_status=ATTESTED|UNATTESTED|UNAVAILABLE
isolation_evidence=<black-box or infrastructure evidence reference>
isolation_allowed_roots=<semicolon-separated roots, or none>
isolation_denied_roots=<semicolon-separated roots, or none>
evidence_source=native|adapter|infrastructure
```

`capabilities` describes what the runtime says it can do. `capabilities_attested`
must be backed by an observable infrastructure result. The Factory Core must use
`scripts/runtime-contract.sh require-capabilities RESULT REQUEST CAPABILITY...`
before treating a mandatory capability as available; for filesystem isolation the
result roots must exactly match the request roots. An adapter declaration alone
cannot satisfy a security capability.

Ordinary native-delegation records do not require a runtime ID. Their
`delegation_id` is an operational identifier supplied by the delegation mechanism;
it supports correlation and does not authenticate a runtime. `runtime_id` in a
runtime result is also an identifier, not authentication by itself. Runtime
attestation is verified only when a mission explicitly requires the corresponding
capability. Missing evidence never becomes an attestation PASS.

## Collector attestation

For an isolated Reviewer, an external collector may emit an additive
`source=collector-attestation` record. The record references the canonical request
and result files and includes their SHA-256 digests, task and pipeline, mission,
G4 diff identity, Reviewer and collector OS identities, and
`independence=reviewer-collector-separated`.

The collector-owned record must be non-writable by the Reviewer. The verifier
`scripts/runtime-attestation.sh` validates the portable runtime contract, exact
request/result correlation, current diff identity, distinct OS identities and
collector ownership. This provides an integrity boundary without making the Core
depend on bubblewrap or another runtime. A cryptographic signature remains
optional for a trusted local collector and becomes necessary only when evidence
must be verified outside that trust boundary.

## Factory/project identity boundary

Preflight evidence records its `subject` explicitly: `factory` is reserved for
the Factory repository root and requires `--factory-root`; `project` identifies
the repository under mission execution. A Factory preflight with `subject=factory`
rejects any other Git root, so a project repository cannot be certified by the
Factory identity. G0/G5 evidence must retain the task, pipeline, repository,
branch, upstream, workspace, and subject expected by the invoking gate.
