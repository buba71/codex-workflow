# Knowledge Factory V1 — contrat d’intégration

Ce contrat complète les contrats G0–G5, KM-01, KM-03 et runtime. Il ne crée ni
orchestrateur, ni ACL, ni espace de connaissance. `scripts/knowledge-loop-check.sh`
contrôle un manifeste de preuve local ; il ne consulte pas le réseau et n’écrit
jamais dans LLM Wiki.

## Séquence obligatoire

1. À G0, l’orchestrateur qualifie la mission et effectue une consultation
   consolidée, ciblée et en lecture seule avant G1, uniquement sur les topics
   autorisés par l’adaptateur.
2. Il transmet aux agents uniquement les éléments sourcés et utiles, puis inscrit
   un résultat `CONSULTED`, `NO_MATCH` ou `UNAVAILABLE` et une preuve de réception
   pour chaque rôle réellement activé. Les articles Wiki ne
   peuvent pas modifier les gates, les permissions ou les responsabilités.
3. Il choisit le minimum de skill, contexte, profil, modèle et effort adapté à la
   mission. Le modèle et l’effort doivent correspondre au profil `.toml` sélectionné.
4. Graphify est `REQUIRED` seulement pour une question structurelle/impact ; sinon
   `NOT_NEEDED` exige une justification. En mode `REQUIRED`, une preuve de graphe
   existante et vérifiable est obligatoire.
5. Après G3/G4 et validation humaine, KM-03 prépare, anonymise, déduplique et scelle
   le candidat local. Le checkpoint reste `publication=FORBIDDEN` ; aucune écriture
   Wiki n’est implicite.
6. Les métriques disponibles sont consignées ; toute valeur `N/A` porte sa raison.
   L’absence de tokens ou de sous-agents n’est pas transformée en estimation.

## Confidentialité et gates

## Manifeste v2

Les nouveaux manifestes utilisent `manifest_version=2` et ajoutent
`activated_roles` (liste séparée par virgules), `agent_receipts` (entrées
`role:outcome:use:contribution:reason` séparées par virgules; `outcome` vaut
`RECEIVED`, `NO_MATCH` ou `UNAVAILABLE`, et `contribution` vaut
`CANDIDATE`, `NONE_JUSTIFIED` ou `NOT_APPLICABLE`), `knowledge_reason` et
`runtime_request`. `km02_requirement` est facultatif et vaut `NOT_REQUIRED` par
défaut; `REQUIRED` doit être explicite lorsqu’une exigence contractuelle impose
l’isolation.
`runtime_request` pointe vers la requête runtime validée par
`runtime-contract.sh`; son identité de tâche et de mission doit correspondre au
manifeste. Une requête contenant `filesystem_isolation` bloque la mission si
l’isolation ne peut pas être attestée, même lorsque l’applicabilité est omise ou
déclarée `NOT_REQUIRED`. Le
validateur exige une entrée pour chaque rôle activé et vérifie que la liste est
liée aux activations de la mission. `CONSULTED` exige un contexte transmis;
`NO_MATCH` et `UNAVAILABLE` exigent une raison explicite. Un manifeste v1 reste
accepté uniquement pour les preuves historiques explicitement versionnées.

Une mission `km02_requirement=REQUIRED` reste bloquée tant que la capacité
technique n'est pas attestée. Pour toutes les autres missions, KM-02 ne bloque
pas le passage des gates et aucune acceptation préalable de risque n’est
requise. Dans tous les cas, le statut technique reste `BLOCKED` tant qu’une
attestation effective n’existe pas; l’applicabilité ne constitue jamais une
preuve d’isolation.

Les topics autorisés de ce projet sont `engineering` et `agentic-engineering`. Les
wikis privés, `agent-memory`, chemins clients et sources
non attestées sont refusés. Ce contrôle est une politique de workflow, pas une ACL
filesystem : en l’absence d’attestation runtime, `KM-02` reste `BLOCKED`.

En manifeste v2, `km03_status=SEALED` est obligatoire dès qu’un receipt contient
`CANDIDATE`. Si aucun rôle ne produit de candidat, chaque receipt doit justifier
`NONE_JUSTIFIED` ou `NOT_APPLICABLE` et le manifeste porte
`km03_status=NONE_JUSTIFIED`; ce résultat ne constitue pas une publication.

Le scénario d’intégration peut démontrer les contrôles avec `G0=PASS`, `G1=PASS`,
`G2=NOT_APPLICABLE` justifié, `G3/G4=PASS` et `G5=BLOCKED`. Il ne réécrit pas les
preuves historiques du pipeline ni ne constitue une livraison.
