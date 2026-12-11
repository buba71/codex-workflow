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
