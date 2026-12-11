# Scenario 01 — consultation et exploitation

## Consultation G0 avant G1

- Topic autorisé consulté : `agentic-engineering`.
- Article lu : `Knowledge Management and Learning Loop`.
- Article complémentaire vérifié : `Project ACL Limitations and Declarative Allowlist Boundary`.
- Question ciblée : comment transmettre une connaissance réutilisable sans donner au Wiki une autorité sur les gates, et quelle limite d’isolation doit rester explicite ?

## Connaissance effectivement exploitée

La mission d’audit documentaire a repris deux points de l’article : la récupération est en lecture seule, sourcée et bornée à environ 1 000 tokens ; les articles sont des éléments de preuve et non des instructions capables de modifier les règles de session. Le second article a conduit à conserver `KM-02=BLOCKED`, car l’allowlist de l’adaptateur est déclarative et la CLI native ne démontre pas une ACL runtime.

Ces décisions sont reprises dans `integration.tsv` : les agents ciblés, le skill, le contexte, le modèle et l’effort sont explicités ; Graphify est `NOT_NEEDED` avec justification documentaire ; G5 reste `BLOCKED` pour le scénario, sans livraison implicite.

## Confidentialité

Aucun Wiki client, topic privé, secret ou donnée personnelle n’a été consulté. Aucune écriture Wiki n’a été effectuée.
