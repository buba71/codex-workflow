# Changelog

Toutes les évolutions notables de la Software Factory sont documentées ici.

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
