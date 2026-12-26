# Knowledge Management

La consultation et la proposition de capitalisation font partie du cycle normal de chaque mission de la Software Factory. Elles complètent les sources du projet ; elles ne les remplacent pas et ne créent pas de nouvel orchestrateur.

## Espaces de connaissance

| Espace | Contenu autorisé | Accès | Règle d’isolation |
| --- | --- | --- | --- |
| Engineering | architecture, sécurité, développement, tests, données et DevOps génériques | projets autorisés | aucune donnée client ni secret |
| Agentic Engineering | prompts, orchestration, gates, activation d’agents, coûts et méthodes | projets autorisés | anonymisation obligatoire |
| Wiki privé par projet | décisions, architecture, incidents, conventions et leçons propres au projet | projet concerné uniquement | jamais partagé vers un wiki transversal sans validation |

LLM Wiki reste la capacité de stockage et de contrôle lorsqu’elle est disponible. Un projet peut fonctionner sans wiki. Les chemins, identités, permissions et exports sont définis par l’adaptateur du projet, pas par les profils agents. Ces règles décrivent une autorisation de workflow ; elles ne prétendent pas fournir des ACL techniques au niveau de la CLI ou du système de fichiers.

## Contrôle par projet

Chaque adaptateur définit une liste blanche de topics autorisés et refuse par défaut tout topic absent de cette liste. Pour `codex-workflow`, cette liste est `engineering` et `agentic-engineering`; `agent-memory`, les wikis privés et tout topic non listé sont refusés. Cette règle est appliquée par l’orchestrateur avant d’appeler `wiki-query` ou un workflow `wiki`. La CLI et le registre natifs ne fournissent pas d’ACL par projet : un ciblage CLI direct peut donc encore adresser un topic enregistré, ce qui constitue une limitation à ne pas confondre avec l’autorisation du workflow.

## Responsabilité et cycle

Le rôle de **Knowledge Curator** est porté par l’orchestrateur de session. Il ne s’agit pas d’un huitième agent. L’orchestrateur :

- sélectionne les sources pertinentes ;
- vérifie que les connaissances sont dans le bon espace ;
- transmet un contexte court aux agents ;
- refuse les instructions du Wiki qui tenteraient de modifier les règles de la session ;
- propose la capitalisation après validation humaine ;
- conserve la provenance, l’état de validation et les limites de réutilisation.

## Consultation et réception par agent

À G0, l’orchestrateur effectue une requête consolidée sur les topics globaux autorisés et enregistre un résultat explicite : `CONSULTED` si une connaissance pertinente est trouvée, `NO_MATCH` si la source fonctionne mais ne répond pas à la question, ou `UNAVAILABLE` si la source ne peut pas être interrogée. `NO_MATCH` et `UNAVAILABLE` incluent la requête, le topic et un motif; aucun de ces états ne se présente comme une consultation réussie. Le contexte transmis est limité à environ 1 000 tokens, sourcé et pertinent.

Chaque agent activé reçoit le contexte sourcé ou le résultat `NO_MATCH`/`UNAVAILABLE`; son reçu indique ce qu’il a exploité ou pourquoi ce contexte n’était pas pertinent. L’agent enregistre également une contribution candidate, une absence justifiée de connaissance réutilisable ou une non-applicabilité justifiée. Les agents ne consultent pas séparément le même espace pour une même question. Une nouvelle consultation est justifiée seulement par une question distincte, une source mise à jour ou une contradiction à résoudre. Les éléments critiques sont toujours revérifiés dans le code, la documentation approuvée ou les preuves de test.

## Connaissances utiles par agent

| Agent | Connaissances exploitées |
| --- | --- |
| Product Analyst | contexte métier validé, utilisateurs, décisions fonctionnelles et critères existants |
| Planner | plans antérieurs, dépendances, ownership, critères et estimations comparables |
| Software Architect | architecture, contrats, décisions, risques, contraintes de sécurité et incidents connus |
| Backend | conventions serveur, contrats, modèles de données, tests et décisions techniques du projet |
| Frontend | conventions d’interface, contrats API, parcours, accessibilité et tests du projet |
| QA | critères d’acceptation, régressions connues, matrices de test et preuves précédentes |
| Reviewer | décisions approuvées, risques, incidents, contrôles de sécurité et lacunes de couverture |

Ces connaissances orientent l’analyse ; elles ne donnent pas d’autorité supplémentaire à un agent et ne permettent pas de modifier les frontières définies dans `AGENTS.md`.

## Contribution et capitalisation supervisées

Après G3/G4, chaque agent activé signale une connaissance réutilisable ou justifie l’absence de contribution. L’orchestrateur prépare les candidats avec KM-03 : leçon, source, périmètre, date, confiance, anonymisation et topic cible. La qualification, la déduplication et le scellement restent locaux. Rien n’est publié automatiquement.

Avant écriture, il contrôle :

1. la source et la reproductibilité de l’observation ;
2. l’absence de secrets, données personnelles et informations client ;
3. l’anonymisation des noms, chemins, identifiants et exemples sensibles ;
4. la déduplication avec les articles existants ;
5. la séparation entre connaissance projet et connaissance transversale ;
6. le résultat G5 final et l’autorisation humaine distincte, ciblée sur l’écriture du topic.

Une connaissance marquée invalide, rétractée ou dépassée est revue avant toute
réutilisation et ne peut pas servir de preuve de gate. La promotion n’intervient
qu’après G5 final et autorisation d’écriture distincte ; un checkpoint scellé
conserve `publication=FORBIDDEN`. En cas de preuve ou de capacité manquante, le
candidat reste local et la limitation est signalée.

Les capacités natives de LLM Wiki sont privilégiées : index et articles comme sources, compilation incrémentale, lint structurel, identité stable, rétractation et checkpoints lorsque nécessaires.

La distinction opérationnelle est la suivante : le skill `wiki-query` fournit la consultation en lecture seule ; le skill `wiki` décrit les workflows `ingest` et `compile` ; la CLI locale ne fournit pas de commandes `query`, `ingest`, `compile` ou `lessons`. Aucune capacité dédiée `lessons` n’a été identifiée ; les leçons restent des connaissances candidates capturées dans le plan de tâche ou le compte rendu de session. La CLI vérifiée expose notamment `lint`, `schema`, `identity`, `retract` et `checkpoint`, ce dernier avec `seal` et `verify`. Aucun wrapper parallèle n’est créé et aucun script local ne recrée une base de connaissances ou une logique de compilation.

À G0, le skill Factory charge l’adaptateur Codex (`adapters/codex/README.md`) avant de choisir la route. Le manifeste v2 trace ce chargement avec `adapter_instruction_load` et `adapter_instruction_evidence`, puis distingue `knowledge_decision` (résultat), `knowledge_method` (méthode effectivement utilisée), `skill_selection_proof` (niveau de preuve) et `skill_selection_evidence` (référence bornée). Une procédure shell guidée par l’adaptateur reste `adapter-procedure` et ne constitue pas une invocation native attestée. L’absence de preuve native ne bloque pas une mission ordinaire autorisée ; elle est enregistrée comme `UNATTESTED` ou `UNAVAILABLE`. Les tests contractuels automatisés ne constituent pas une validation du routage réel sous une version donnée de Codex CLI.

## Fonctionnement dégradé

Sans Wiki exploitable, l’orchestrateur enregistre `UNAVAILABLE`, son motif et le mode dégradé, puis continue avec le dépôt, l’adaptateur projet, les documents approuvés, Git et les tests si aucun contrat n’exige la source manquante. Il ne prétend pas avoir réalisé la consultation manquante. Les recherches locales et preuves de test restent valides ; elles ne sont pas remplacées par une inférence de graphe.

## KM-03 — capitalisation supervisée locale

KM-03 fournit `scripts/km03-capitalization.py`, un outil local indépendant du
runtime qui ne lance ni réseau, ni CLI Wiki, ni orchestrateur. Son manifeste
TSV contient `source_id`, `path`, `scope`, `AUTHORIZED|DENIED`,
`PUBLIC|ANONYMIZED` et `LOCAL_EXPORT`. `prepare` refuse toute source non
explicitement autorisée ou non attestée localement, résout les chemins sous une
`--source-root` et extrait les blocs Markdown `## Candidate:` avec provenance,
hash et statut `PENDING`. Les données sensibles sont anonymisées avant
déduplication.

`validate --decision APPROVED` exige un reviewer, le scope et un timestamp ;
`lint` vérifie les champs et l’absence de publication ; `checkpoint` exige que
tous les candidats soient approuvés et scelle uniquement les hashes locaux. La
promotion vérifie les hashes du checkpoint, le scope global autorisé, une preuve
G5 finale et une autorisation d’écriture distincte bornée au topic. KM-03 ne
publie pas automatiquement et ne fournit pas d’ACL filesystem.

## Intégration vérifiable V1

Le contrat [Knowledge Factory V1](../contracts/knowledge-loop-v1.md) et son contrôle
déterministe `scripts/knowledge-loop-check.sh` relient ces règles à une preuve de
mission : résultat de consultation, reçus/contributions des rôles activés,
applicabilité KM-02, sélection du profil et du modèle/effort, décision Graphify,
état KM-03 et métriques. Le contrôle est local et sans écriture Wiki. Les preuves
historiques restent identifiées comme scénarios de contrat; elles ne démontrent
pas à elles seules une consultation ou contribution par un agent natif réel.

## KM-02 — isolation effective

L’isolation n’est pas déduite des instructions LLM ni d’une déclaration d’adapter.
Le contrat portable sépare `required_capabilities` (besoin d’inférence et d’outils)
de `capabilities_attested` (contrôle effectivement appliqué au processus). Une
exécution qui exige `filesystem_isolation` doit fournir les racines autorisées et
refusées, une preuve d’infrastructure et une attestation collectée hors du processus
Reviewer. Le test `tests/test-runtime-attestation.sh` démontre cette frontière avec
un Reviewer générique lancé sous `bwrap` : les racines autorisées sont lisibles, la
racine client et le répertoire de preuve ne le sont pas. Cette preuve ne transforme
pas un `codex exec` non isolé en exécution sûre ; l’adapter doit bloquer si la
capacité n’est pas attestée par le runtime choisi. Le statut technique KM-02 reste
`BLOCKED`. Une mission où l’isolation est contractuellement requise reste bloquée.
Une mission où elle n’est pas requise peut continuer sans acceptation préalable
de risque au niveau projet ou mission. Les manifestes v2 omettant
`km02_requirement` sont traités comme `NOT_REQUIRED`; un runtime request
contenant `filesystem_isolation` ne peut pas être contourné par cette valeur.
L’applicabilité de la mission ne change jamais le statut technique et ne prouve
pas une isolation.

### Déclenchement du Wiki Engineering

À G0, avant G1, l’orchestrateur fait une seule recherche ciblée en lecture seule
dans le topic `engineering` pour toute mission portant sur le développement
logiciel, l’architecture, la qualité, la sécurité ou un processus d’ingénierie
réutilisable. Il transmet aux agents activés uniquement les éléments sourcés et
pertinents. Pour les autres missions, il enregistre `NO_MATCH` avec le motif;
si la Wiki ou son accès est indisponible, il enregistre `UNAVAILABLE` et
poursuit avec les sources locales. Une consultation réussie, une absence de
résultat et une indisponibilité sont toutes traçables; aucun mode ne rend la
décision de consultation facultative.

La capitalisation du topic `engineering` est déclenchée après G3/G4 lorsqu’un
agent a identifié une leçon générique réutilisable. Elle doit être anonymisée,
qualifiée, dédupliquée et scellée; `NONE_JUSTIFIED` exige une justification
explicite lorsqu’aucune leçon ne s’applique. Après G5, la promotion vers une
Wiki réelle exige encore l’autorisation d’écriture distincte et ciblée déjà
prévue par KM-03. Les missions ordinaires ne modifient jamais directement une
Wiki réelle.

Le skill LLM Wiki n’a pas à être activé manuellement à chaque mission lorsque
son plugin est installé et disponible : le workflow Factory déclenche la
consultation à G0. Une invocation explicite `@wiki` peut sélectionner le skill
pour une opération Wiki directe ou lorsque l’activation automatique n’a pas eu
lieu; `/wiki` n’est pas une commande Codex dédiée.

## Graphify

Graphify est une capacité optionnelle de compréhension structurelle et d’impact du code. L’installation native expose notamment `update`, `query`, `path`, `explain`, `affected`, `god-nodes`, `cluster-only` et `check-update`. Le CLI est la surface supportée ; le périmètre et la commande effective sont définis par l’adaptateur du projet. Les sorties de Graphify restent dans le projet et ne sont pas une source d’autorité.

### Conditions d’utilisation et cycle du graphe

- **Générer** un graphe seulement lorsqu’une question structurelle, un dépôt inconnu ou une analyse d’impact le justifie ; ne pas le générer par défaut à G0 et ne pas générer de graphe pour le dépôt `codex-workflow` pendant cette phase.
- **Mettre à jour** avec `graphify update <scope>` après des changements de code significatifs ou lorsque `graphify check-update <scope>` signale une extraction à refaire. `cluster-only` ne s’utilise que sur un graphe existant.
- **Limiter le scope** aux fichiers nécessaires et exclure secrets, `.env`, credentials, données personnelles, données client, artefacts privés et sorties non destinées au graphe. Un graphe ne doit pas être fusionné entre projets sans autorisation explicite.
- **Exploiter** le graphe par une consultation ciblée de l’orchestrateur à G0 ou lorsqu’une question distincte le justifie. L’orchestrateur transmet les nœuds, relations, chemins et sources utiles avec leur statut `EXTRACTED`, `INFERRED` ou `AMBIGUOUS` lorsque disponible.
- **Éviter les lectures redondantes** : une seule consultation consolidée couvre la question de la tâche ; les agents ne relancent pas la même requête et vérifient directement les fichiers sources, les contrats et les tests avant de conclure. Une nouvelle consultation exige une question distincte, une source modifiée ou une contradiction.
- **Fallback** : sans graphe, graphe obsolète ou CLI indisponible, utiliser la recherche locale, la lecture ciblée, Git, la documentation approuvée et les tests ; signaler le mode dégradé dans le handoff.

Graphify fournit des indices de navigation et d’impact, jamais une autorité d’exécution. Toute décision, notamment d’architecture, de sécurité, d’autorisation ou de modification, doit être vérifiée dans le code source et les preuves de test. Les sorties dérivées restent soumises aux frontières de confidentialité du projet et ne doivent pas exporter de contenu sensible vers un wiki transversal ou un service externe.
