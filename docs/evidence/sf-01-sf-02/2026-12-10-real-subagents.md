# SF-01 / SF-02 — Preuves natives de délégation

## Provenance et chronologie

Cette preuve a été enregistrée le 2026-12-10 à partir des handoffs natifs reçus dans
la session `01a25cc6-9884-7582-bedf-160b2cd93f60`. Elle ne prétend pas authentifier
cryptographiquement le runtime ; elle conserve les identifiants de délégation, missions,
résultats et gates effectivement rapportés.

1. G0 : préflight du dépôt permanent `PASS`, workspace dirty déclaré.
2. Planner `01a25cdf-9f23-7af1-9268-71b286160e83` : G1 `PASS`, liste v1
   `planner,qa,reviewer` initialisée/confirmée, aucune modification.
3. Avant l’exécution Backend, l’obligation a évolué en v2 : ajout justifié de `backend`;
   G0 et le handoff G1 v1 restent inchangés et ne sont pas réécrits.
4. Backend `01a25cd5-ff1e-7171-99f5-f0a199d01e0c` : implémentation et correctifs P1,
   tests SF-01/SF-02 et SF-03 `PASS`, aucun commit/push.
5. QA `01a25cde-252d-7471-8da5-ee95b8cf8764` : revalidation des tests et scénarios
   `PASS`, G3 réel signalé `BLOCKED` avant présence du manifeste runtime.
6. Reviewer initial `01a25e96-5d13-7e82-884d-f1d2e2836400` : G4 `BLOCKED` faute de
   manifeste et de scope déclarés ; il a produit deux findings P1.
7. Backend a corrigé ces deux findings dans le dépôt correct ; les tests ont repassé.
8. QA a revalidé après correction : tests `PASS`, G3 réel encore `BLOCKED` jusqu’à
   l’enregistrement de cette preuve et du manifeste.
9. Reviewer `01a260e1-c5cd-75b2-b4e9-2c0dbc4f90bb` : revalidation G4 après correction
   du manifeste, verdict `PASS`, aucun finding actionnable ; preuve G4 enregistrée
   ensuite, sans être utilisée pour déclencher la revue.
10. La transition G3 est conservée comme `BLOCKED` initial puis `PASS` final, avec une
   preuve de transition rattachée à G3, au task et au pipeline. Elle ne réécrit aucun
   handoff antérieur.

## Identités et indépendance

| Rôle | Runtime ID | Mission | Résultat | Indépendance |
| --- | --- | --- | --- | --- |
| Planner | `01a25cdf-9f23-7af1-9268-71b286160e83` | confirmer G1, périmètre et rôles requis | PASS | hors implémentation/QA |
| Backend | `01a25cd5-ff1e-7171-99f5-f0a199d01e0c` | implémenter et corriger le contrôleur | PASS | owner implémentation |
| QA | `01a25cde-252d-7471-8da5-ee95b8cf8764` | exécuter les tests et revalider G3 | PASS tests / BLOCKED G3 runtime | hors implémentation |
| Reviewer | `01a260e1-c5cd-75b2-b4e9-2c0dbc4f90bb` | revue G4 indépendante finale | PASS | distinct Backend/QA |

Le Reviewer initial n’est pas utilisé comme preuve G4 finale, car son statut était
`BLOCKED` avant manifeste. Aucun résultat de revue n’est promu rétroactivement.

## Limites

Les outils natifs ont fourni les identifiants de délégation utilisés ici, mais le dépôt
ne peut pas vérifier l’authenticité cryptographique de ces événements. Le manifeste est
donc une preuve de traçabilité et de cohérence contrôlable, non une preuve autonome que
le runtime externe a exécuté chaque mission. G5 technique et validation humaine restent
distincts : le manifeste demeure `human_validation=PENDING` et ne constitue pas un G5
final.
