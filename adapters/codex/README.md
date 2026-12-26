# Codex runtime adapter

This directory is the Codex-specific boundary. The Factory Core does not import,
invoke or depend on these details.

## Mapping

| Portable contract | Codex surface | Evidence rule |
|---|---|---|
| `runtime_kind` | `codex-cli` or Codex app-server deployment identity | record the actual runtime identity |
| `spawn_native_agent` | native sub-agent delegation | retain the native delegation identifier |
| `run_command` | Codex shell execution | report command result, not a prompt claim |
| `filesystem_isolation` | Codex sandbox / permission profile | requires an infrastructure black-box attestation |
| `approval_flow` | Codex approval policy | record policy and effective outcome |

The current installation can enforce a profile for an explicitly invoked
`codex sandbox`, but the tested native `codex exec` sub-agent did not inherit the
filesystem profile. Therefore this adapter must report
`filesystem_isolation=UNATTESTED` for KM-02 and the Core validator must return
`BLOCKED` for that mandatory capability.

This is a mapping and evidence adapter, not a new orchestrator, runtime wrapper or
security implementation. The infrastructure remains responsible for effective
filesystem, network and credential enforcement.

## Knowledge Loop v2 routing

At G0, the Software Factory skill loads this adapter document before selecting a
knowledge route. For a targeted, read-only lookup, select the discovered
`wiki-query` skill. Select `wiki` only when the requested workflow is a Wiki
management operation such as ingest, compile, lint or checkpoint. The allowlist
(`engineering`, `agentic-engineering`) is checked before either route.

The mission evidence records three separate facts: `knowledge_decision` is the
consultation result; `knowledge_method` is the method actually used
(`wiki-query`, `wiki`, `adapter-procedure` or `none`); and
`skill_selection_proof` records whether native skill selection was attested
(`ATTESTED`, `UNATTESTED`, `UNAVAILABLE` or `NOT_APPLICABLE`). A shell procedure
that follows this document is recorded as `adapter-procedure`, never as an
attested skill invocation. Missing native selection evidence does not block an
ordinary authorized mission, but it must remain explicit in the receipt.
The optional `adapter_instruction_load` and `adapter_instruction_evidence`
fields separately record whether this document was loaded (`LOADED` or
`UNAVAILABLE`) and the bounded evidence (`adapter-read` or `none`). This load
record is not a native skill-selection proof.
