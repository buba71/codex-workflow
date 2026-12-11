# Intégration Knowledge Factory V1 — plan ciblé

## 1. Context & Objective

Brancher les capacités déjà décrites par KM-01, KM-03 et les contrats de confidentialité sur une preuve locale, sans modifier le pipeline G0–G5 ni créer un orchestrateur parallèle. L’objectif est de rendre vérifiables la consultation G0 avant G1, la transmission et l’exploitation du contexte, le routage mission/capacités, le choix conditionnel de Graphify, la capitalisation KM-03 après validation humaine et la collecte des métriques disponibles.

## 2. Scope & Acceptance Criteria

- Contrat d’évidence lisible et contrôleur déterministe sans réseau ni écriture Wiki.
- Topics autorisés limités à `engineering` et `agentic-engineering`; aucune source client.
- Le scénario fictif prouve qu’un article consulté influence le routage et la décision Graphify.
- KM-03 reste local, anonymisé, dédupliqué, `PENDING` avant validation puis `SEALED` après validation de scénario; aucune publication.
- KM-02 reste `BLOCKED` et G0–G5 historiques restent inchangés.

## 3. Technical Approach

Ajouter un contrat Markdown et un validateur Bash minimal qui contrôlent un manifeste de scénario. Réutiliser les profils `.codex/agents`, `scripts/km03-capitalization.py` et les sorties locales de métriques; ne pas réécrire Python, appeler le réseau, lancer Graphify ou écrire dans le Wiki.

## 4. Implementation Tasks & Ownership

- Session owner: contrat, validateur et fixture ciblée.
- QA: test shell rouge puis vert, suite de régression existante.
- Reviewer: inspection finale de la diff et des limitations; aucune modification de code par le reviewer.

## 5. Execution Strategy

G0 est exécuté avant modification. Le test d’intégration est écrit et observé en échec, puis le validateur et la preuve de scénario sont ajoutés. La consultation Wiki reste en lecture seule et les sorties KM-03 sont temporaires ou explicitement scellées sans publication.

## 6. Validation Strategy

Tester les cas nominal, topic interdit, connaissance transmise mais non exploitée, Graphify requis sans preuve et KM-03 avant validation humaine. Exécuter ensuite tous les tests shell du dépôt et vérifier l’absence de commit/push.

## 7. Risks & Decisions

- Le Wiki et les règles d’accès natives ne fournissent pas d’ACL projet effective: le manifeste n’est pas une preuve d’isolation runtime.
- L’absence de graphe est acceptable ici car la mission est documentaire; tout scénario structurel devra fournir une consultation Graphify vérifiée.
- La validation humaine du scénario est une fixture de test; elle n’autorise aucune publication réelle.

## 8. Progress & Completion

- [x] G0 et consultation Wiki ciblée inspectés.
- [x] Écrire et faire échouer le test d’intégration.
- [x] Implémenter le contrat et le validateur minimal.
- [x] Exécuter le scénario KM-03 et la suite de régression.
- [x] Vérifier diff, limitations et absence de publication.
