# KM-03 — Capitalisation supervisée des connaissances

## Intent

Préparer localement des candidats de connaissance à partir de sources fictives
explicitement autorisées, avec provenance, anonymisation, déduplication,
confidentialité, validation humaine et preuves locales. Le candidat reste un
artefact non publié ; LLM Wiki n'est pas appelé.

## Scope

- Inclus : manifeste de sources autorisées, extraction de blocs `## Candidate:`,
  anonymisation déterministe, empreinte de déduplication, validation humaine,
  lint et checkpoint local.
- Exclus : consultation ou écriture de Wikis clients, publication, réseau,
  synchronisation Git, KM-02, SF-04 et tout nouvel orchestrateur.
- Anti-objectifs : transformer une allowlist déclarative en ACL filesystem,
  compiler ou publier un article Wiki automatiquement.

## Approach

Un utilitaire Python de bibliothèque standard, invoqué localement par une CLI,
lit uniquement des fichiers contenus dans la racine `--source-root` et dont le
manifeste porte `authorization=AUTHORIZED` et `attestation=LOCAL_EXPORT`. Les
racines Wiki locales connues (`.wiki`, `agent-memory`) sont refusées. Les blocs candidats sont préparés
dans un répertoire de sortie local avec métadonnées de provenance et statut
`PENDING`. Les patterns secrets/personnels (email, chemin absolu, UUID,
jeton) sont anonymisés avant fingerprint ; les collisions sont dédupliquées.
Un second passage exige `APPROVED` avec reviewer, scope et timestamp ; `lint`
refuse les champs absents, les valeurs sensibles et toute sortie publiée ;
`checkpoint` scelle les hashes locaux dans un fichier JSON sans écrire ailleurs.

## Constraints and evidence

La solution n'essaie pas de fournir l'isolation technique manquante de KM-02 :
elle borne les entrées par chemins réels et refuse les symlinks hors racine,
mais toute garantie OS/runtime reste une limitation explicite. Les tests
couvrent autorisation absente, chemin hors racine, anonymisation, doublon,
validation manquante, contenu sensible résiduel, checkpoint et absence de
publication. SF-03 G0 est exécuté avant modification ; aucun commit/push.
