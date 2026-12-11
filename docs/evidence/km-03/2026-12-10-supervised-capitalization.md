# KM-03 — preuves de capitalisation supervisée

Date : 2026-12-10

## Périmètre

- Sources fictives locales uniquement ; aucun Wiki client ou remote n'est ciblé.
- Candidats préparés dans un répertoire temporaire, hors dépôt de connaissances.
- Aucun commit, push, publication ou nouvel orchestrateur.
- KM-02 et SF-04 restent `BLOCKED` conformément au périmètre demandé.

## Contrôles

| Contrôle | Résultat |
|---|---|
| Source `DENIED` dans le manifeste | `BLOCKED` |
| Symlink vers une source hors `--source-root` | `BLOCKED` |
| Email, chemin absolu, UUID dans la source | anonymisés avant sortie |
| Candidats au contenu identique sous titres distincts | un seul fingerprint conservé |
| Checkpoint avec candidat `PENDING` | `BLOCKED` |
| Validation humaine explicite de tous les candidats | `APPROVED` |
| Lint des candidats validés | `PASS` |
| Checkpoint local | `SEALED`, hashes uniquement |
| Répertoire `published` | interdit par lint |

## Limites

Le manifeste et la résolution de chemin attestent le périmètre de l'opération
locale, mais ne constituent pas une ACL filesystem ni une garantie runtime. La
confidentialité technique de Wikis clients reste hors de KM-03 et demeure
bloquée par KM-02. Le format d'extraction est volontairement borné aux blocs
Markdown `## Candidate:` ; les autres formats doivent être préparés par une
étape explicitement autorisée, sans élargir cet outil.
