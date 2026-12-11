# PILOT-01 — isolated Wiki promotion proof

This fixture demonstrates the final Knowledge Factory loop using only the
approved candidates referenced by the durable `PILOT-01` checkpoint.

## Results

- `promote` verified `SEALED`, candidate hashes, approval status and provenance.
- Three approved candidates became three concept articles in this isolated Wiki.
- Each article retains checkpoint, candidate, source, source hash and fingerprint.
- The targeted test seeded an existing fingerprint and observed `DEDUPLICATED`;
  the durable Wiki contains one article per unique fingerprint.
- The targeted query `preserve evidence` returned two articles with their source
  paths; the mission record is in [pilot-01-wiki-mission.txt](../pilot-01-wiki-mission.txt).
- No real Wiki, network, API, gate or publication was used.

## Durable references

- Source checkpoint: [PILOT-01 checkpoint](../../../../km-03/pilot-01/checkpoint.json)
- Promotion code: [km03-capitalization.py](../../../../../../scripts/km03-capitalization.py)
- Targeted test: [test-km03-wiki-integration.sh](../../../../../../tests/test-km03-wiki-integration.sh)
