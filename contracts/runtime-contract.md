# Runtime-neutral execution contract

The Factory Core exchanges line-oriented UTF-8 records. Blank lines and lines
starting with `#` are ignored. Each other line is exactly `key=value`; duplicate
keys are invalid. Lists are comma-separated and must not contain empty items.

## Request

Required keys:

```text
contract_version=1
kind=request
task_id=<stable task identity>
runtime_kind=<adapter identity>
role=<portable role>
mission=<bounded mission>
workspace=<workspace identity>
required_capabilities=<comma-separated capability names>
knowledge_scope=<bounded scope>
isolation_policy=<policy identity>
isolation_allowed_roots=<semicolon-separated expected roots, or none>
isolation_denied_roots=<semicolon-separated expected roots, or none>
```

## Result

Required keys:

```text
contract_version=1
kind=result
task_id=<stable task identity>
runtime_kind=<adapter identity>
runtime_id=<runtime execution identity>
status=PASS|FAIL|BLOCKED|NOT_RUN
capabilities=<declared comma-separated capabilities>
capabilities_attested=<attested comma-separated capabilities>
isolation_status=ATTESTED|UNATTESTED|UNAVAILABLE
isolation_evidence=<non-empty evidence reference when ATTESTED>
isolation_allowed_roots=<semicolon-separated roots, or none>
isolation_denied_roots=<semicolon-separated roots, or none>
evidence_source=native|adapter|infrastructure
```

`require-capabilities` succeeds only when every requested capability is present in
both `capabilities` and `capabilities_attested`. `filesystem_isolation` additionally
requires `isolation_status=ATTESTED`, a non-empty evidence reference, explicit
allowed and denied roots, and an evidence source other than a declaration-only value.
A declaration is never an attestation.

The contract is deliberately independent of any model vendor, CLI, MCP server or
particular sandbox implementation.
