# SF-04 — Runtime-neutral Reviewer attestation

## Scope

This is a new validation scenario. It does not rewrite or promote the historical
SF-04 `BLOCKED` manifest and does not change KM-02, which remains `BLOCKED`.

## Mechanism

- A generic Reviewer process is executed once inside a bubblewrap user namespace.
- The implementation is mounted read-only and the collector evidence directory is
  not mounted in the Reviewer namespace.
- The Reviewer result is written to an inbox; the collector validates the request,
  result, task/runtime identity, mission and G4 diff fingerprint before writing a
  collector-owned, non-writable attestation.
- `scripts/runtime-attestation.sh` remains runtime-neutral. Bubblewrap is used only
  by the executable test fixture and is not imported by the Factory Core.

## Acceptance evidence

Command:

```text
bash tests/test-runtime-attestation.sh
```

Observed results:

- real isolated Reviewer execution: `PASS`;
- implementation write attempt: blocked by the OS;
- own evidence write attempt: blocked by the OS boundary;
- invalid diff attestation: `BLOCKED`;
- G4 collector evidence and G5 technical gate: `PASS`;
- second runtime label (`fixture-b`) accepted by the portable contract without a
  second execution;
- SF-01/SF-02/SF-03 regression suites: `PASS`.

## Boundaries

The collector boundary provides integrity and identity separation for the tested OS
isolation model. It is not a cryptographic signature scheme and does not authenticate
a privileged or remote host. Historical native evidence remains unchanged.
