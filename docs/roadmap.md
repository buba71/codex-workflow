# Feuille de route

## État de la préparation v1.1.0

- SF-03 : contrôles G0/G5 disponibles et vérifiés.
- SF-01/SF-02 : activation et preuves de revue intégrées ; la cohérence locale
  est contrôlable, mais l'authenticité d'un runtime externe ne l'est pas.
- KM-03 : capitalisation locale supervisée validée sur le corpus PILOT-01 ;
  preuves durables conservées dans `docs/evidence/km-03/pilot-01/`.
- SF-04 : `BLOCKED`, isolé dans `experimental/runtime-isolation`.
- KM-02 : `BLOCKED`, isolé dans `experimental/runtime-isolation`.

## Avant publication

1. Revue humaine de la diff et des preuves accumulées.
2. Vérification que le périmètre final exclut SF-04 et KM-02 ; leurs gates restent
   inchangés et bloqués, sans contournement.
3. Vérification finale du périmètre, puis autorisation séparée du commit, du tag
   et du push.

## Sujets différés

- Obtenir une preuve runtime authentifiable pour la revue indépendante SF-04,
  dans `experimental/runtime-isolation`.
- Fournir une isolation technique effectivement attachée aux sous-agents pour
  KM-02, dans `experimental/runtime-isolation`.
- Évaluer séparément une déduplication sémantique ; elle n'est pas requise pour
  v1.1.0 et n'est pas implémentée dans cette préparation.
