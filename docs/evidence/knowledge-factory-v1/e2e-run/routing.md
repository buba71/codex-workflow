# E2E fictif — routage mission

## Mission

`feature-development`, complexité `standard`, fixture locale sans dépendance ni
accès externe. G0 a vérifié le dépôt Factory permanent ; le travail applicatif
reste dans `/tmp/sf-v1-e2e.m9WUUd`.

## Routage effectif

| Rôle | Mission | Modèle / effort | Contexte transmis | Skill/session |
|---|---|---|---|---|
| Planner | scope et critères | `gpt-5.6-terra` / `high` | Wiki ciblé + AGENTS/gates | `software-factory` |
| Backend | implémentation minimale | `gpt-5.6-luna` / `medium` | règle advisory, gates autoritaires | `software-factory`, TDD |
| QA | acceptance et syntaxe | `gpt-5.6-luna` / `medium` | critères et test rouge/vert | `software-factory`, verification |
| Reviewer | revue indépendante | `gpt-5.6-luna` / `medium` | mêmes preuves sourcées, sans autorité supplémentaire | `software-factory`, verification |

Le contexte Wiki a été transmis au routage ; aucun agent n’a relancé la même
consultation. Le Reviewer a été lancé sans le contexte des résultats Backend/QA
et a inspecté les fichiers réels.
