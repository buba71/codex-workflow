# Portable runtime evidence v2

New evidence records may add these fields to the historical SF-01/SF-02 manifest;
existing records remain valid and are not rewritten.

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
