# SF-03 — Preflight hardening

## 1. Context & Objective

Renforcer G0 et G5 par un contrôle déterministe fondé sur Git et le système de fichiers, configurable par le Project Adapter, sans chemin machine codé dans le noyau.

## 2. Scope & Acceptance Criteria

- G0 expose la racine Git, l’identité du dépôt, la branche, l’upstream et l’état du worktree.
- G0 échoue si la racine, l’identité ou la branche attendues ne correspondent pas.
- Un workspace temporaire est refusé pour les opérations persistantes ; il est accepté pour les tests et sur autorisation explicite.
- G5 échoue si un livrable configuré n’existe pas à sa destination permanente.
- Les paramètres viennent de l’adapter ; aucun chemin local n’est codé dans le contrôle générique.
- Les cas conformes et non conformes sont automatisés.

## 3. Technical Approach

Ajouter un script Bash qui reçoit les attentes de l’adapter par options, utilise exclusivement les commandes Git natives pour l’identité et le worktree, puis vérifie les destinations de livrables avec `test`, `cd` et `pwd -P` afin d’éviter la dépendance à une variante de `realpath`. L’upstream attendu est obligatoire dans l’appel. Le contrat et l’intégration seront documentés dans le template d’adapter et les références G0/G5.

## 4. Implementation Tasks & Ownership

- Test : scénarios shell isolés avec dépôts temporaires créés par Git.
- Implémentation : contrôle G0/G5 générique.
- Documentation : contrat d’appel, règles workspace et critères d’acceptation.

## 5. Execution Strategy

Travail dans le workspace permanent imposé. Aucun agent, Quality Gate existant, remote, commit ou push ne sera modifié. Les tests utilisent des workspaces temporaires uniquement comme fixtures de test.

## 6. Validation Strategy

Exécuter les tests conformes et non conformes, puis relancer le contrôle dans le dépôt permanent avec ses paramètres d’identité. Vérifier `git status` et la liste des fichiers modifiés.

## 7. Risks & Decisions

Le contrôle ne peut pas déduire une autorisation humaine ; celle-ci est un paramètre explicite fourni par l’orchestrateur/adaptateur. L’état dirty est rapporté par défaut et peut être rendu bloquant par politique d’adapter, afin de préserver les modifications locales compatibles.

## 8. Progress & Completion

- [x] Tests rouges écrits et observés, dont absence de `PASS` lors d’un échec G5
- [x] Contrôle implémenté avec validation de l’upstream obligatoire et sortie `PASS` finale
- [x] Documentation intégrée, y compris la résolution de chemin portable
- [x] Suite SF-03 verte et périmètre vérifié

## 9. Correction SF-03

- `bash tests/test-sf-preflight.sh` : PASS
- `bash -n scripts/sf-preflight.sh tests/test-sf-preflight.sh` : PASS
- Les tests couvrent désormais l’upstream omis et l’absence de `PASS` si un livrable G5 manque.

## 10. Gates et validation humaine

- G4 : `GO` — contre-revue indépendante terminée, trois anomalies résolues.
- G5 : validation humaine accordée le 2026-12-09.
- Livraison autorisée : commit et push autorisés ; aucune release ne doit être publiée.

## 11. Preuves G3/G4 et clôture G5

- G3 : `PASS` — `bash tests/test-sf-preflight.sh` et `bash -n scripts/sf-preflight.sh tests/test-sf-preflight.sh` réussis ; les cas conformes, upstream omis et G5 sans livrable sont couverts.
- G4 : `PASS` — Reviewer `01a25cc1-89f6-7a41-91f7-fd1372d77c1d`, contre-revue indépendante des trois anomalies ; aucune régression détectée.
- Limitation G4 : aucun adapter consommateur concret n’est présent dans ce dépôt ; la cohérence a été vérifiée contre le script et le template Project Adapter.
- G5 : contrôle final exécuté après validation humaine ; commit/push limités aux fichiers SF-03, sans publication de release.
