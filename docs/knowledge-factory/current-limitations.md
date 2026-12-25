# Limitations actuelles

- La création et la configuration des dépôts privés ne sont pas automatisées par KM-01 : l’opérateur doit créer le dépôt, configurer le remote et gérer les droits.
- Le plugin GitHub disponible ne fournit pas, dans ce flux validé, une création fiable de dépôt privé avec toutes les protections attendues ; cette étape reste manuelle.
- Git ne synchronise pas les métadonnées du hub et le contenu des topics dans un seul commit : deux dépôts impliquent deux commits et deux pushes.
- Les exclusions `.gitignore` et le scan par motifs ne détectent pas tous les secrets ; une revue humaine et une gestion correcte des credentials restent nécessaires.
- La restauration dépend de l’accessibilité des remotes privés et de la disponibilité des sauvegardes du hub et de `agent-memory`.
- Le lint peut produire `inbox/.processed/` localement ; cet artefact doit rester hors publication.
- Le helper de migration n’est pas une synchronisation récurrente et contient des chemins/opérations dépendants de l’environnement opérateur.
- **KM-02 — isolation technique :** reste `BLOCKED` pour le sous-agent natif `codex exec` testé : il n'hérite pas de l'allowlist filesystem et peut encore lire un wiki client par chemin explicite. Toute mission exigeant contractuellement `filesystem_isolation` reste bloquée sans attestation d'infrastructure. Une mission qui ne l’exige pas ne peut continuer qu’avec acceptation humaine persistante au niveau projet, et chaque mission doit référencer l’acceptation applicable. Cette règle autorise explicitement le risque résiduel, sans prouver ni simuler d’isolation technique. La preuve et l’addendum historiques sont conservés dans `docs/evidence/km-02/`.
- **SF-04 — runtime abstraction :** `BLOCKED`. Le contrat et l'adaptateur
  valident les champs déclarés et les preuves fournies, mais le dépôt ne peut
  pas authentifier cryptographiquement l'identité ni l'indépendance d'un
  Reviewer runtime externe. Les preuves complètes sont conservées dans
  `docs/evidence/sf-04/` et `docs/evidence/km-02/`.
- **KM-03 — déduplication :** la déduplication est déterministe par fingerprint
  du contenu normalisé. Elle ne détecte pas les doublons sémantiquement
  équivalents rédigés différemment ; cette limite est non bloquante pour
  PILOT-01 et la préparation v1.1.0.

Ces limites sont des contraintes connues, pas des automatisations à implémenter dans cette capitalisation.
