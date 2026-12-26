# Changelog

Toutes les évolutions notables de la Software Factory sont documentées ici.

## [1.2.1] — 2026-12-26

### Correctifs

- À G0, le skill Software Factory charge et applique l’adaptateur Codex pour le
  routage Knowledge Loop. Les reçus distinguent le résultat de consultation,
  la méthode exécutée et le niveau de preuve de sélection du skill.
- Les tests du contrat ne sont pas présentés comme une validation du routage
  réel sous une version donnée de Codex CLI. KM-02 et KM-03 restent inchangés.

## [1.2.0] — 2026-12-26

### Ajouts

- Espace opérationnel projet configurable, repo-relatif et ignoré par Git, pour
  les plans internes de mission et les preuves G0–G5. Les livrables techniques
  restent dans les chemins versionnés du projet.
- Baseline G0 lié par empreinte pour les changements hors scope; G5
  bloque les changements métier apparus hors du scope déclaré.
- Procédure de migration v1.1.1 et de synchronisation manuelle reproductible par
  tag et commit, sans chemin de machine ni installateur ajouté.

### Compatibilité

- Les preuves et intégrations historiques v1.1.1 restent exploitables et ne sont
  ni déplacées ni réécrites. Les entrées natives de découverte runtime et les
  profils d’agents sont conservés lorsqu’ils sont requis.

### Limites

- La découverte et l’installation de Skills restent propres au runtime; aucun
  mécanisme universel de découverte n’est introduit. KM-02 et SF-04 ne changent
  pas de statut ou d’applicabilité.

## [1.1.1]

### Correctifs

- G5 limite G2 `NOT_APPLICABLE` aux pipelines et situations autorisés par le
  contrat, avec justification et preuve concordantes; l’exception Audit exige
  toujours un scope sans changement. Les gates obligatoires et tous les contrôles
  d’identité, de provenance, de fingerprint et de validation humaine restent exigés.
- G5 applique les responsabilités et l’applicabilité de chaque pipeline : preuve
  d’orchestrateur/déterministe pour G0 et les cas N/A autorisés, agents natifs pour
  les gates d’implémentation, QA et revue lorsqu’ils sont requis. Discovery et
  Recovery diagnostic peuvent clôturer leurs gates sans implémentation selon le
  contrat; le Reviewer n’est requis que lorsque G4 l’est. Les propriétaires,
  missions, raisons de non-applicabilité et fingerprint restent liés au manifeste,
  au plan G1 et aux preuves sources.
- Les preuves ordinaires tracent les identifiants de délégation sans les présenter
  comme des identités runtime authentifiées. Les attestations avancées sont exigées
  seulement lorsqu’une capacité est explicitement requise; une exigence d’isolation
  non attestée reste bloquante.
- Chaque gate peut vérifier sa preuve avant progression; G5 consolide ces artefacts.
  La reprise rejoue G0 et refuse les preuves dont la mission, le périmètre ou
  l’empreinte ne correspond plus. Les reçus Knowledge Loop v2 référencent la preuve
  du rôle au lieu de dupliquer son identité.

## [1.1.0] — 2026-12-26

Évolution mineure compatible avec v1.0.0. KM-02 reste techniquement `BLOCKED`
mais n’est plus un prérequis par défaut; les missions exigeant explicitement
l’isolation filesystem restent bloquées sans attestation effective.

### Ajouts

- SF-03 : préflight déterministe G0/G5 configurable par l'adaptateur, avec
  contrôle de racine Git, identité, branche, upstream, workspace et livrables.
- SF-01/SF-02 : manifeste d'activation, preuves natives et contrôle des gates
  G0–G5, avec revue indépendante obligatoire lorsque requise.
- KM-03 : préparation locale de candidats, provenance, anonymisation,
  déduplication déterministe, validation humaine, lint, checkpoint scellé et
  promotion contrôlée par preuve G5 et autorisation d’écriture distincte.
- Knowledge Loop : consultation tracée à G0 (`CONSULTED`, `NO_MATCH` ou
  `UNAVAILABLE`), reçus et décisions de contribution par agent activé, et
  validation du cycle dans les gates existants.
- Applicabilité KM-02 par mission : l’isolation reste techniquement `BLOCKED`;
  elle est non bloquante par défaut et ne requiert aucune acceptation préalable.
  Une mission exigeant explicitement `filesystem_isolation` reste bloquée sans
  attestation effective.
- Preuves durables de PILOT-01 sous `docs/evidence/km-03/`.

KM-02 n’est pas résolu techniquement et aucun résultat de ces changements ne
constitue une preuve d’isolation filesystem. SF-04 reste hors périmètre; ses
travaux expérimentaux et les preuves KM-02 historiques sont préservés dans
`docs/evidence/sf-04/` et `docs/evidence/km-02/`.

### Compatibilité

- Les pipelines V1, les sept profils d'agents et les documents de référence de
  v1.0.0 restent utilisables.
- Aucun changement d'API applicative, de dépendance, de publication ou de
  synchronisation Wiki n'est introduit.

### Limites et gates

- SF-04 reste `BLOCKED`. KM-02 reste techniquement `BLOCKED`; seules les missions
  exigeant explicitement l’isolation sont bloquées sans attestation.
- La déduplication KM-03 n'est pas sémantique.

## [1.0.0] — 2026-12-09

- Première publication du workflow Codex portable et stack-neutral.
