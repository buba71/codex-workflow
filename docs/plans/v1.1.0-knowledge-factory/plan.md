# Knowledge Factory v1.1.0 — plan d’exécution

## Addendum — simplification KM-02

Décision de livraison : KM-02 reste techniquement `BLOCKED`, mais n’est pas un
prérequis général des missions. L’applicabilité omise vaut `NOT_REQUIRED`; aucune
acceptation du risque par projet ou mission n’est exigée. Une mission qui requiert
explicitement `filesystem_isolation` reste bloquée sans attestation effective.
Le Knowledge Loop v2, KM-03, les autres gates et SF-04 ne changent pas.

## 1. Context & Objective

La version v1.1.0 rend le cycle opérationnel des connaissances effectif : chaque
mission consulte une source pertinente ou trace un résultat `NO_MATCH` ou
`UNAVAILABLE`; chaque agent activé reçoit une preuve de contexte et produit une
contribution candidate ou une absence explicitement justifiée. Les candidats
anonymisés, dédupliqués et scellés pourront être promus vers les sujets globaux
autorisés seulement après G5 et autorisation d’écriture distincte.

KM-02 demeure techniquement `BLOCKED`. Une mission pour laquelle l’isolation
filesystem n’est pas explicitement requise peut avancer sans acceptation humaine
préalable du risque. Cette règle ne constitue jamais une preuve d’isolation ni
une dérogation à une exigence contractuelle d’isolation.

## 2. Scope & Acceptance Criteria

Inclus : contrat Knowledge Loop, validateur et gate d’agents existants,
capitalisation KM-03, documentation Factory et tests ciblés. Les composants
existants sont réutilisés : `knowledge-loop-check.sh`, `sf-agent-gate.sh`,
`km03-capitalization.py`, contrats runtime et preuves de mission.

- Une consultation G0 est obligatoire et son résultat est traçable (`CONSULTED`,
  `NO_MATCH` ou `UNAVAILABLE`), avec source, motif et mode dégradé quand utile.
- Chaque rôle réellement activé a une réception de contexte vérifiable et une
  exploitation, une non-pertinence ou une indisponibilité justifiée.
- Chaque rôle activé fournit `CANDIDATE`, `NONE_JUSTIFIED` ou
  `NOT_APPLICABLE` avec provenance et justification.
- Les sujets globaux restent limités à `engineering` et
  `agentic-engineering`; les sujets privés, `agent-memory`, secrets et données
  client sont refusés.
- KM-03 conserve anonymisation, déduplication, intégrité, validation et
  scellement. Une promotion exige G5 final, l’autorisation distincte d’écriture,
  le candidat approuvé et le checkpoint scellé; elle ne commit ni ne publie.
- `KM-02=REQUIRED` est bloqué sans `filesystem_isolation=ATTESTED`.
- L’applicabilité KM-02 omise vaut `NOT_REQUIRED`, sans acceptation persistante;
  `NOT_REQUIRED` ne peut pas contredire une capacité runtime exigée.
- Une qualification minimale avec agents natifs réels et connaissances
  fictives prouve réception, usage, contribution puis réutilisation dans une
  autre mission fictive. Les tests déterministes et cette preuve agentique sont
  présentés séparément.

Exclus : solution d’isolation (Bubblewrap, Docker ou autre), changement du
contrat runtime, nouvel orchestrateur, nouvelle infrastructure, accès aux Wikis
clients, commit, push et publication.

## 3. Technical Approach

1. Faire évoluer `contracts/knowledge-loop-v1.md` et
   `scripts/knowledge-loop-check.sh` vers un manifeste explicite de résultat de
   consultation, de réception/contribution par rôle et d’applicabilité KM-02.
   Le validateur croise les rôles avec le manifeste d’activation existant plutôt
   que de faire confiance à une liste déclarative.
2. Étendre `scripts/sf-agent-gate.sh` afin que la gate finale exige l’évidence
   Knowledge Loop des rôles réellement activés, tout en conservant ses contrôles
   G0–G5 et l’absence de faux `PASS` technique.
3. Généraliser `scripts/km03-capitalization.py` : promotion de tout sujet global
   autorisé correspondant au scope du candidat, avec checkpoint scellé,
   référence G5 et autorisation explicite d’écriture. Conserver les protections
   de provenance, confidentialité, anonymisation et déduplication.
4. Aligner `AGENTS.md`, le skill Factory, les guides et templates : consultation
   obligatoire, capitalisation proposée après preuves G3/G4 et validation humaine
  G5, mode dégradé et applicabilité KM-02 explicitement conditionnelle.
5. Ajouter des fixtures temporaires de Wiki exclusivement fictives. La preuve
   agentique emploie deux missions fictives et des agents natifs : le premier
   consomme un contexte synthétique et produit un candidat; après promotion
   contrôlée dans le Wiki temporaire, le second consomme cette connaissance.

## 4. Implementation Tasks & Ownership

| Tâche | Responsable | Dépendance | État |
| --- | --- | --- | --- |
| Plan versionné G1 | Planner | G0 `PASS` | `PASS` — vérifié par le session owner |
| Contrat Knowledge Loop et validateur | Backend / session owner | plan G1 | `PASS` |
| Évidence par agent et intégration `sf-agent-gate` | Backend / session owner | contrat | `PASS` |
| Applicabilité conditionnelle KM-02 | Backend / session owner | contrat, validateur et tests | `PASS` |
| Généralisation/promotion KM-03 | Backend / session owner | contrat | `PASS` |
| Documentation v1.1.0 | session owner | comportement validé | `PASS` |
| Tests déterministes et qualification native fictive | QA / session owner | implémentation | `PASS` |
| Revue indépendante de la diff | Reviewer | G3 `PASS` | `PASS` — revue indépendante finale, aucune anomalie ouverte |
| Préparation de livraison, validation humaine | session owner / humain | G4 | à faire |

Les changements attendus se limitent notamment à `AGENTS.md`, le skill,
`docs/codex-workflow.md`, `docs/knowledge-management.md`,
`templates/AGENTS.project.md`, `contracts/knowledge-loop-v1.md`, les trois
scripts existants ci-dessus, leurs tests, `CHANGELOG.md`, `docs/roadmap.md` et
la limitation KM-02. Aucun agent ne modifie les fichiers hors de son périmètre.

## 5. Execution Strategy

1. G0 : préflight déterministe, identité du dépôt, branche et diff.
2. G1 : valider ce plan et son périmètre avant G2.
3. G2 : appliquer les changements par petites étapes dans l’ordre contrat,
   validateurs/gates, KM-03, documentation; conserver les scripts et contrats
   runtime inchangés.
4. G3 : exécuter d’abord les tests ciblés négatifs et positifs, puis les
   régressions. Exécuter la qualification native minimale avec uniquement des
   fichiers temporaires fictifs; collecter les identifiants/résultats d’agents
   distinctement des preuves déterministes.
5. G4 : confier la diff finale et les résultats au Reviewer indépendant; corriger
   les défauts bloquants et relancer les validations concernées.
6. G5 : préparer les preuves pour validation humaine. Aucun commit, push,
   publication ou promotion réelle sans autorisation ultérieure.

## 6. Validation Strategy

- `tests/test-knowledge-loop.sh` : consultation trouvée, absence de résultat,
  indisponibilité, source/provenance, refus de topic, réception et contribution
  de chaque rôle activé, et KM-02 requis/non requis.
- `tests/test-sf-agent-gate.sh` : cohérence entre activation réelle et preuves
  Knowledge Loop, et G5.
- `tests/test-km03-capitalization.sh` et
  `tests/test-km03-wiki-integration.sh` : anonymisation, qualification,
  déduplication, scellement/intégrité, refus sans G5/autorisation, promotion
  autorisée et réutilisation interprojets dans un Wiki temporaire.
- Exécuter les tests runtime et gates de non-régression touchés; vérifier la
  syntaxe des scripts modifiés.
- Qualification native : agent A reçoit une connaissance fictive sourcée,
  l’exploite et propose une leçon générique; après qualification/promotion de
  fixture, agent B d’un projet fictif différent reçoit et exploite cette leçon.
  Les refus et preuves de trace sont archivés temporairement puis nettoyés.

Une réussite ne permet aucun statut `PASS` pour KM-02 faute d’attestation
filesystem indépendante.

## 7. Risks & Decisions

- La consultation obligatoire peut être indisponible : le contrat conserve
  `UNAVAILABLE`, le motif et le mode dégradé, au lieu d’inventer une
  consultation.
- KM-02 demeure une limitation technique documentée; l’applicabilité de la
  mission ne doit jamais être présentée comme une isolation effective.
- Les manifestes ne sont pas des ACL. Ils n’affirment pas d’isolation technique;
  les missions où celle-ci est exigée restent bloquées.
- La promotion reste une écriture sensible : G5 et l’autorisation séparée
  préviennent la publication automatique; le dépôt de Wiki temporaire est le
  seul support utilisé en tests.
- Les réponses d’agents sont non déterministes : la qualification native est
  une preuve d’exécution complémentaire, sans remplacer les tests
  déterministes. Toute exposition de donnée réelle stoppe l’essai.

Décision : aucun composant, adapter ou infrastructure additionnel n’est créé;
le skill demeure le point d’entrée et l’orchestrateur existant coordonne le
cycle.

## 8. Progress & Completion

- [x] G0 `PASS` : dépôt attendu, `main` propre à
  `0abe9bfe269512f6bf70a9c2582d007a480eba4d`, puis branche de travail autorisée
  créée.
- [x] G1 `PASS` : plan vérifié et accepté comme base de G2.
- [x] G2 : six chantiers implémentés, sans modification du contrat runtime.
- [x] G3 : tests ciblés/régressions et qualification native fictive exécutés.
- [x] G4 `PASS` : revue indépendante finale effectuée après corrections et revalidation QA.
- [x] G5 initial : `BLOCKED` car l’ancien contrat exigeait une acceptation KM-02;
  l’addendum de simplification retire cette condition et porte ses propres preuves.

Estimation : 3–5 jours pour implémentation et tests, 0,5–1 jour pour revue et
préparation de livraison. Cette estimation suppose que les primitives de tests
et de délégation natives existantes restent disponibles; une indisponibilité du
runtime ou un besoin d’architecture non couvert bloque l’étape concernée.
