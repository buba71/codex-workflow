# SF-04 — Runtime Abstraction

## Intent

Découpler le Factory Core et la Knowledge Factory des conventions d'un runtime
agentique particulier, tout en conservant les sous-agents natifs disponibles et les
preuves SF-01, SF-02, SF-03.

## Approches considérées

1. **Réécrire le workflow autour d'un nouveau runtime** — rejeté : trop intrusif,
   contraire à la contrainte d'évolution minimale et inutile pour Codex.
2. **Ajouter un orchestrateur/broker commun** — rejeté : cela créerait une nouvelle
   autorité d'exécution et ne résoudrait pas l'attestation de l'infrastructure.
3. **Contrats neutres + adaptateurs minces** — retenu : le Core valide des requêtes,
   résultats, capacités et attestations ; chaque runtime traduit ces contrats et
   l'infrastructure applique effectivement les politiques.

## Périmètre

### Objectifs

- définir des contrats réutilisables par plusieurs runtimes ;
- rendre les rôles et obligations portables ;
- isoler la cartographie Codex dans `adapters/codex/` ;
- bloquer déterministiquement une capacité obligatoire absente ou seulement déclarée ;
- préserver les gates et preuves historiques.

### Hors périmètre

- implémenter un runtime agentique ;
- modifier Codex, ses permissions ou son sandbox ;
- créer un second adaptateur réel ;
- résoudre KM-02 : son statut reste `BLOCKED` tant que l'attestation effective des
  sous-agents Codex n'est pas disponible.

## Décisions techniques

- Les contrats utilisent un format texte ligne-à-ligne neutre, validable avec Bash,
  sans dépendance à Codex, Python, jq ou un service externe.
- Le Factory Core ne connaît que les statuts, capacités et attestations génériques.
- Une capacité de sécurité n'est satisfaite que si elle est à la fois déclarée et
  attestée par une preuve d'infrastructure.
- Les preuves historiques restent inchangées ; les nouvelles preuves peuvent ajouter
  `runtime_kind`, `capabilities` et `isolation_attestation`.
- L'adaptateur Codex documente la correspondance avec `codex exec`, `codex sandbox`
  et les profils natifs, sans les invoquer depuis le Core.

## Critères d'acceptation

- aucun script sous `scripts/`, aucun contrat sous `contracts/` et aucun test
  contractuel ne référence Codex ;
- un runtime fictif peut produire un résultat attesté accepté ;
- une capacité manquante ou non attestée produit `BLOCKED` sans `PASS` ;
- les tests SF-01/SF-02/SF-03 restent verts ;
- KM-02 reste explicitement `BLOCKED`.
