# Correction G0/G5 — séparation Factory / projet

Cette preuve additive corrige l’anomalie identifiée dans `sf-v1-e2e` sans
réécrire les preuves historiques.

- dépôt Factory : `/home/david/workspace/codex-workflow`
- dépôt projet : identité distincte, contrôlée par le sujet `project`
- `subject=factory` exige explicitement `--factory-root` et refuse tout autre
  dépôt Git
- `sf-agent-gate.sh` appelle désormais le préflight avec `subject=project`
- KM-02 reste `BLOCKED` et le candidat KM-03 reste `PENDING`

La preuve négative correspondante est [negative-preflight.txt](negative-preflight.txt).
