# Knowledge Factory V1 — contrat d’intégration

Ce contrat complète les contrats G0–G5, KM-01, KM-03 et runtime. Il ne crée ni
orchestrateur, ni ACL, ni espace de connaissance. `scripts/knowledge-loop-check.sh`
contrôle un manifeste de preuve local ; il ne consulte pas le réseau et n’écrit
jamais dans LLM Wiki.

## Séquence obligatoire

1. À G0, l’orchestrateur qualifie la mission et effectue au plus une consultation
   consolidée, ciblée et en lecture seule avant G1, uniquement sur les topics
   autorisés par l’adaptateur.
2. Il transmet aux agents uniquement les éléments sourcés et utiles, puis inscrit
   les consommateurs et le contexte transmis dans la preuve. Les articles Wiki ne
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

Les topics autorisés de ce projet sont `engineering` et `agentic-engineering`. Les
wikis privés, `agent-memory`, chemins clients et sources
non attestées sont refusés. Ce contrôle est une politique de workflow, pas une ACL
filesystem : en l’absence d’attestation runtime, `KM-02` reste `BLOCKED`.

Le scénario d’intégration peut démontrer les contrôles avec `G0=PASS`, `G1=PASS`,
`G2=NOT_APPLICABLE` justifié, `G3/G4=PASS` et `G5=BLOCKED`. Il ne réécrit pas les
preuves historiques du pipeline ni ne constitue une livraison.
