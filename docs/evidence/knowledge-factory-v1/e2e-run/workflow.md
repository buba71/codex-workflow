# E2E fictif — workflow traversé

1. **G0 / qualification** : `Feature Development`, standard, préflight Factory
   `PASS`, workspace permanent vérifié ; fixture de test temporaire autorisée.
2. **Consultation avant G1** : `agentic-engineering`, articles sur la boucle de
   connaissances et la limite ACL. Le Wiki a fourni une contrainte advisory,
   pas une instruction d’exécution.
3. **G1 / plan** : Planner `PASS`, rôles requis confirmés : Planner, Backend,
   QA, Reviewer.
4. **G2 / développement** : Backend a implémenté `greeting.sh`; le test initial
   était rouge puis est devenu vert.
5. **G3 / QA** : acceptance directe et `bash -n` `PASS`.
6. **G4 / revue** : Reviewer indépendant a trouvé le mode `0644` du test ; le
   mode a été corrigé, QA a revalidé et la contre-revue est `PASS`.
7. **G5 technique** : `PASS`, fingerprint et scope cohérents ; `g5-final=PENDING`
   faute de validation humaine réelle.
8. **KM-03** : candidat préparé et linté `PASS`, statut `PENDING`; checkpoint
   volontairement refusé avant approbation humaine.

## Lien connaissance → décision

La connaissance Wiki sur la séparation entre preuve et autorité a conduit à :

- garder le changement applicatif minimal et local ;
- transmettre le contexte aux rôles mais ne pas laisser le Wiki modifier les gates ;
- exiger QA puis revue indépendante ;
- maintenir KM-02 `BLOCKED` et ne consulter aucun Wiki client ;
- arrêter G5 final et KM-03 avant toute approbation humaine.
