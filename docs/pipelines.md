# Software Factory Pipelines

Ce document est la référence autoritative V1 des cinq pipelines. Le DOCX d’architecture
n’est pas la source normative V1.

Ce document décrit les chaînes de production minimales de la Software Factory. Il complète [docs/codex-workflow.md](codex-workflow.md) sans remplacer les responsabilités des agents ni les gates G0–G5.

## Règles communes

Chaque pipeline est qualifié à G0, planifié à G1 et clôturé à G5 après validation
humaine. Un gate non requis est `NOT_APPLICABLE` avec justification ; un contrôle non
exécuté est `NOT_RUN` et ne permet jamais G5. Les autres résultats sont `PASS`, `FAIL`
ou `BLOCKED`. L’orchestrateur vérifie identité et accessibilité avant chaque
délégation et conserve la traçabilité des décisions.

G5 est interdit si un gate requis est `FAIL`, `BLOCKED`, `NOT_RUN` ou `NOT_APPLICABLE` sans justification. Les preuves minimales sont le dépôt/racine/workspace, branche, upstream et diff, l’activation des rôles et sous-agents, les préflights exécutés et les résultats de gates. Les contrôles déclaratifs sont les règles ci-dessus ; les handoffs, identités et résultats sont vérifiables ; les contrôles automatisés restent ceux des outils natifs et de l’adaptateur consommateur.

Pour SF-01/SF-02, le manifeste d’activation est initialisé à G0 puis confirmé à G1.
Chaque agent requis doit référencer une preuve native de délégation rattachée au `task_id`,
au pipeline et au gate ou agent concerné. Les ajouts de rôles sont justifiés et versionnés ;
les retraits imposent une requalification et une validation humaine. Le contrôleur local démontre la cohérence du manifeste et l’actualité du diff,
mais ne peut pas authentifier cryptographiquement un runtime externe.

Le contexte Wiki ou Graphify transmis à une tâche est limité à environ 1 000 tokens. Une seule consultation consolidée à G0 est pilotée par l’orchestrateur ; une nouvelle consultation n’est permise que pour une question distincte, une source mise à jour ou une contradiction à résoudre. Les agents ne relancent pas la même consultation dans la même session.

## Pipelines V1

| Pipeline | Entrée | Agents habituels | Livrable principal | Contrôles |
| --- | --- | --- | --- | --- |
| Discovery | besoin ou idée | Product Analyst, Planner | périmètre, user stories, critères d’acceptation | G0–G1; G2–G4 `NOT_APPLICABLE` si non requis |
| Audit | projet existant | Software Architect, QA, Reviewer | diagnostic sourcé, risques et priorités | G0–G1, G3–G4; G2 `NOT_APPLICABLE` si aucune modification |
| Recovery | projet instable | Software Architect, Planner, QA, Reviewer | plan de stabilisation et preuves de régression | G0–G5 |
| Feature Development | évolution validée | Planner, Backend et/ou Frontend, QA, Reviewer selon risque | évolution testée et revue | G0–G5 |
| Bug Resolution | défaut reproductible | Backend ou Frontend, QA, Reviewer selon risque | correction et test de non-régression | G0–G5 |

Les pipelines de modernisation, intégration IA, livraison et maintenance restent compatibles avec ce modèle, mais ne sont pas industrialisés par la V1.

Le préflight est proportionné : Discovery vérifie la demande, l’identité du projet et
les sources accessibles ; Audit vérifie l’identité, l’accès en lecture, la branche et
les outils d’inspection ; Recovery, Feature Development et Bug Resolution ajoutent les
dépendances, runtime, services et commandes de validation réellement nécessaires.

## Séquencement par gate

1. **G0 — Preflight** : qualifier la demande, inspecter l’adaptateur projet, consulter Graphify ou le Wiki uniquement si cela réduit une incertitude, puis transmettre les extraits utiles.
2. **G1 — Plan** : définir périmètre, ownership, dépendances, risques et critères d’acceptation.
3. **G2 — Implementation** : les agents Backend et Frontend modifient seulement leur surface assignée.
4. **G3 — QA** : QA relie les critères à des preuves reproductibles et sépare défaut applicatif et blocage d’environnement.
5. **G4 — Review** : Reviewer réalise une revue indépendante de la diff et des risques.
6. **G5 — Delivery** : après validation humaine, l’orchestrateur propose la capitalisation et les opérations de livraison autorisées.

### Règles opérationnelles Graphify

Graphify est consulté par l’orchestrateur uniquement lorsque la structure, les relations ou l’impact du code réduisent une incertitude de la tâche. La génération n’est pas automatique à G0 : elle exige un scope minimal défini par l’adaptateur ; l’actualisation utilise `graphify update` après changement significatif ou `graphify check-update` positif. Les agents reçoivent une consultation consolidée et ne relisent pas le graphe pour la même question. Ils vérifient toujours les résultats dans les fichiers sources, les contrats et les tests. En l’absence de graphe ou de CLI, le pipeline continue en mode dégradé avec recherche locale, documentation, Git et tests, et le handoff le signale.

## Boucle d’apprentissage

```text
Tâche → preuves G3/G4 → validation humaine G5
      → métriques et enseignements candidats
      → anonymisation/déduplication
      → Wiki projet ou Engineering / Agentic Engineering
      → consultation ciblée d’une tâche future
```

La capitalisation ne modifie pas automatiquement les règles d’exécution. Une connaissance réutilisable doit être sourcée, dépersonnalisée, validée et rattachée au bon périmètre.
