# Changelog

Toutes les évolutions notables de la Software Factory sont documentées ici.

## [1.1.0] — préparation, non publiée

Cette version est proposée comme évolution mineure compatible avec v1.0.0.
Elle n'est ni taguée ni publiée : G5 reste soumis à validation humaine.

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
  une mission où elle n’est pas contractuellement requise ne peut continuer
  qu’avec acceptation humaine persistante au niveau projet, tracée et applicable.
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

- SF-04 reste `BLOCKED`. KM-02 reste techniquement `BLOCKED`; les missions
  exigeant l’isolation restent bloquées, et les autres restent bloquées tant
  qu’une acceptation projet persistante correspondante n’est pas approuvée.
- La déduplication KM-03 n'est pas sémantique.

## [1.0.0] — 2026-12-09

- Première publication du workflow Codex portable et stack-neutral.
