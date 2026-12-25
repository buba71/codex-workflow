# Feuille de route

## État de la préparation v1.1.0

- SF-03 : contrôles G0/G5 disponibles et vérifiés.
- SF-01/SF-02 : activation et preuves de revue intégrées ; la cohérence locale
  est contrôlable, mais l'authenticité d'un runtime externe ne l'est pas.
- KM-03 : capitalisation locale supervisée validée sur le corpus PILOT-01 ;
  preuves durables conservées dans `docs/evidence/km-03/pilot-01/`.
- SF-04 : `BLOCKED` pour l’authenticité et l’indépendance d’un runtime externe ;
  le contrat runtime-neutre et la preuve générique sont testés dans
  `contracts/`, `scripts/runtime-contract.sh` et `tests/test-runtime-attestation.sh`.
- KM-02 : `BLOCKED` pour les sous-agents natifs non attestés ; la preuve historique
  et l’addendum sont conservés dans `docs/evidence/km-02/`. L’applicabilité est
  désormais déclarée par mission : `REQUIRED` reste bloquant sans attestation;
  `NOT_REQUIRED` exige une acceptation humaine projet persistante et correspondante.
  Cette acceptation ne change jamais le statut technique.

## Avant publication

1. Revue humaine de la diff et des preuves accumulées.
2. Vérifier SF-04 reste `BLOCKED` et KM-02 reste techniquement `BLOCKED`; les
   missions `REQUIRED` restent bloquées, et `NOT_REQUIRED` ne progresse qu’avec
   acceptation projet persistante applicable. Aucun `PASS` technique KM-02.
3. Vérification finale du périmètre, puis autorisation séparée du commit, du tag
   et du push.

## Sujets différés

- Obtenir une preuve runtime authentifiable pour la revue indépendante SF-04,
  sans remplacer le contrat runtime-neutre par une dépendance fournisseur.
- Fournir une isolation technique effectivement attachée aux sous-agents pour
  KM-02, avec une attestation d’infrastructure correspondant aux racines demandées.
- Évaluer séparément une déduplication sémantique ; elle n'est pas requise pour
  v1.1.0 et n'est pas implémentée dans cette préparation.
