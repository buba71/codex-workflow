# V1.2.1 — Knowledge Loop v2 / Codex routing

## 1. Context & Objective

Pipeline Bug Resolution, complexité Standard. Corriger le routage des skills LLM Wiki dans l’adaptateur Codex et distinguer le résultat de consultation, la méthode réellement utilisée et le niveau de preuve. Préserver la compatibilité des reçus existants et préparer la version corrective v1.2.1.

## 2. Scope & Acceptance Criteria

- À G0, router la consultation factuelle en lecture seule vers `wiki-query` si le skill est disponible ; réserver `wiki` aux workflows Wiki qu’il couvre.
- Le skill `software-factory` doit charger explicitement `adapters/codex/README.md` à G0 et appliquer son routage; enregistrer dans la preuve de mission que l’adaptateur a été lu et quelle route a été choisie.
- Enregistrer séparément l’issue Knowledge Loop (`CONSULTED`, `NO_MATCH`, `UNAVAILABLE`), la méthode exécutée et le niveau de preuve de sélection.
- Une preuve formelle de sélection absente ne bloque pas une mission ordinaire si la consultation autorisée et sa méthode sont correctement documentées.
- Préserver les manifestes v1 et les reçus v2 existants sans nouveaux champs.
- Ne pas ajouter de MCP, contourner l’allowlist, écrire dans le Wiki ni modifier KM-02/KM-03.

## 3. Technical Approach

Conserver le cœur portable. Décrire le routage propre à Codex dans `adapters/codex/README.md`; étendre le contrat Knowledge Loop v2 par des champs optionnels rétrocompatibles; valider leur cohérence dans le contrôleur existant. Les preuves observables ne doivent jamais être présentées comme preuve d’une sélection native si le runtime ne l’expose pas.

## 4. Implementation Tasks & Ownership

- Planner / orchestrateur : maintenir le plan et les critères.
- Backend : adaptateur Codex, champs optionnels du contrat et validations ciblées du contrôleur.
- QA : tests de compatibilité et cas de routage/preuve ciblés.
- Reviewer : revue indépendante du diff et des frontières KM-02/KM-03.
- Documentation : corriger les formulations d’activation, README et entrée CHANGELOG v1.2.1.

## 5. Execution Strategy

Attendre l’acceptation humaine de ce plan. Ensuite implémenter uniquement les surfaces listées, conserver les preuves locales préexistantes, et ne pas effectuer d’opération Wiki. Toute méthode ou preuve nouvelle reste optionnelle pour accepter les reçus antérieurs.

## 6. Validation Strategy

- Régression ciblée du validateur Knowledge Loop : manifeste v1, manifeste v2 historique sans champs nouveaux, méthode native attestée, méthode documentée sans preuve formelle, indisponibilité, et combinaisons incohérentes.
- Séparer les tests contractuels automatisés (qui valident schéma et cohérence) de la validation de routage réelle sous Codex CLI 0.180.0. La preuve réelle consigne version, chargement de l’adaptateur, méthode réellement utilisée et niveau de preuve de sélection; l’absence d’événement de sélection native reste explicite.
- Vérifier que les reçus séparent l’issue de consultation des reçus de délégation et que KM-02/KM-03 gardent leurs contrôles existants.
- Revue indépendante G4 ; ne lancer aucun test non lié à cette évolution.

## 7. Risks & Decisions

- Codex peut ne pas exposer un événement de sélection de skill. Le champ de preuve devra alors refléter cette limite et ne pas bloquer une mission ordinaire.
- La CLI runtime utilisée est Codex CLI 0.180.0; aucun résultat contractuel ne prouve à lui seul son comportement réel.
- `wiki-query` est présent dans le cache du plugin mais non exposé par le catalogue natif de cette session. Le protocole en lecture seule a été appliqué par `adapter-procedure`; la sélection native est `UNATTESTED`.
- Les onze changements locaux de mode `100755` → `100644` via Windows UNC et les quatre preuves non suivies sont hors scope et doivent rester inchangés.
- KM-02 reste techniquement `BLOCKED`; KM-03 reste local, supervisé et sans publication implicite.

## 8. Progress & Completion

- [x] G0 : dépôt, branche initiale, tag, HEAD, upstream et état local relevés.
- [x] Branche corrective dédiée créée : `fix/v1.2.1-knowledge-loop-codex-routing`.
- [x] G1 : Bug Resolution / Standard approuvé; exigences ajoutées pour chargement effectif de l’adaptateur et validation runtime distincte.
- [x] G2 : chargement explicite de l’adaptateur, champs optionnels, validation et tests ciblés implémentés.
- [x] G3 contractuel : `bash tests/test-knowledge-loop.sh` PASS; `git diff --check` PASS.
- [x] G3 runtime : Codex CLI 0.180.0; topic autorisé `engineering`, résultat `NO_MATCH`, méthode `adapter-procedure`, sélection native `UNATTESTED`.
- [x] G4 finding MAJOR : le routage pouvait omettre la preuve de chargement adaptateur; correctif ciblé ajouté, tests de couplage repassés.
- [x] G4 : PASS après correction MAJOR et contre-revue indépendante.
- [ ] G5 : validation humaine reçue; clôture technique en attente de la consolidation vérifiable des artefacts de mission.
