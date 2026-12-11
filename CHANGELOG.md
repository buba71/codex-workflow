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
  déduplication déterministe, validation humaine, lint et checkpoint scellé.
- Preuves durables de PILOT-01 sous `docs/evidence/km-03/`.

Le périmètre de la release n’inclut pas SF-04 ni KM-02. Leurs travaux
expérimentaux et leurs résultats sont préservés dans `docs/evidence/sf-04/` et
`docs/evidence/km-02/`; ils ne sont pas nécessaires aux capacités validées de
v1.1.0.

### Compatibilité

- Les pipelines V1, les sept profils d'agents et les documents de référence de
  v1.0.0 restent utilisables.
- Aucun changement d'API applicative, de dépendance, de publication ou de
  synchronisation Wiki n'est introduit.

### Limites et gates

- SF-04 et KM-02 restent `BLOCKED` et sont hors du périmètre v1.1.0.
- La déduplication KM-03 n'est pas sémantique.

## [1.0.0] — 2026-12-09

- Première publication du workflow Codex portable et stack-neutral.
