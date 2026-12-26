# SF-01 / SF-02 — Contrat de manifeste et preuves

Le manifeste est une preuve de session, pas une identité runtime. Il est généré par
l’orchestrateur, initialisé à G0 et confirmé à G1. Une évolution de la liste des agents
est versionnée : un ajout porte une justification ; un retrait exige une requalification
et une validation humaine. Aucun manifeste ultérieur ne réécrit l’historique précédent.

## Champs obligatoires

Le format est une ligne `clé=valeur`, avec une ligne `activation=role|delegation_id|mission|execution_status|result|evidence_path[|runtime_execution_id]` par agent. `delegation_id` est l'identifiant opérationnel fourni par le mécanisme de délégation; il ne constitue pas une identité runtime authentifiée. `runtime_execution_id` est facultatif et déclaratif. `execution_status` vaut `PENDING`, `RUNNING`, `COMPLETED` ou `BLOCKED`; `result` vaut `NOT_RUN`, `PASS`, `FAIL` ou `BLOCKED`. Les manifestes v1 gardent leur forme historique, sans garantie d'authentification.

- Identité : `manifest_version`, `task_id`, `pipeline`, `repo_root`, `branch`, `upstream`.
- Agents : `required_agents_g0`, `required_agents_g1`, `agents_version_g0`, `agents_version_g1`.
- Gates : `g0_status` à `g5_status`, `gate_evidence_g0` à `gate_evidence_g4`; chaque preuve porte une source permise par le responsable du gate, `gate`, `task_id`, `pipeline` et `result` cohérents. G0 accepte une preuve `orchestrator-deterministic` liée à la sortie du préflight; lorsqu’un manifeste Knowledge Loop v2 existe, la preuve G0 référence ce manifeste et celui-ci trace la consultation. G1 accepte une preuve native Planner ou Software Architect lorsque l’un de ces rôles conduit le plan, ou une preuve `orchestrator-deterministic` pour un mini-plan Simple. G2/G3/G4 PASS exigent respectivement la preuve native de l’implémenteur, QA et Reviewer; G4 accepte aussi l’attestation collecteur existante. Une preuve `orchestrator-deterministic` ne peut justifier que G0, un mini-plan Simple ou les gates N/A permis par le pipeline.
- Revue : v2 utilise `implementation_delegation_id`, `qa_delegation_id`, `reviewer_delegation_id` et `g4_fingerprint`; v1 conserve les anciens champs comme traces historiques non authentifiées.
- G3 : `g3_initial_status`, `g3_final_status`, `g3_transition_evidence` si un état initial `BLOCKED`, `FAIL` ou `NOT_RUN` devient `PASS`.
- G5 : `g5_technical_status`, `human_validation`, `g5_final_status`.
- Périmètre : une ou plusieurs options `--scope-path` de l’appel, hors manifeste et métadonnées.

Une activation peut être enregistrée `PENDING` ou `RUNNING` sans preuve de clôture G4.
Chaque gate utilise `scripts/sf-agent-gate.sh verify-gate` sur la preuve qui lui
correspond avant de passer au gate suivant. G0 réexécute le préflight à la reprise.
Pour G5, chaque agent requis à G1 doit être `COMPLETED` avec `result=PASS`. Sa preuve
native référencée doit exister et contenir des valeurs cohérentes avec l’activation :
`source=native-delegation`, `role`, `delegation_id`, `mission`, `task_id`, `pipeline`
et `result=PASS`. Cette trace n'atteste pas l'identité du runtime.
L’absence ou l’incohérence donne `BLOCKED`.

## Garanties techniques démontrées

Le contrôleur Bash vérifie effectivement la racine, le remote, la branche, l’upstream,
les livrables SF-03, les champs, les doublons, les délégations distinctes, les preuves
présentes, les statuts de gates et l’empreinte SHA-256 du contenu et de l’état Git des
fichiers du périmètre. G4 et G5 vérifient que l’empreinte correspond à l’état courant ;
une modification ultérieure du périmètre invalide les preuves affectées.

## Contrôles déclaratifs et limites runtime

Les missions, owners, statuts et la source native sont déclarés dans des artefacts
fournis au contrôleur. Le dépôt ne possède pas l’autorité du runtime de délégation et
ne peut pas cryptographiquement prouver qu’un service externe a exécuté un agent ni que
son artefact n’a pas été forgé. Une preuve native est donc obligatoire comme artefact,
mais sa provenance externe reste une limitation documentée et soumise à la revue
indépendante. Le manifeste conforme ne doit jamais être présenté seul comme preuve réelle
d’exécution.

Le passage G3 `BLOCKED` à `PASS` conserve l’état initial et exige une preuve de transition
explicitement rattachée à G3, au task et au pipeline. Il ne réécrit pas les handoffs
antérieurs et ne prouve pas rétrospectivement l’exécution runtime.

## G5

G5 consolide les preuves déjà vérifiées par gate et émet `PASS: g5-technical` si chaque gate requis est `PASS` et chaque
gate `NOT_APPLICABLE` est autorisé par le pipeline, justifié, prévu à G1 avec le
même motif et lié à sa preuve.
Discovery permet G2–G4 N/A lorsqu’ils ne sont pas requis; Audit permet G2 N/A
uniquement si le scope est inchangé; Recovery permet G2 N/A pour un diagnostic sans
implémentation; Feature Development et Bug Resolution permettent G4 N/A avec une
justification de risque. Un Reviewer doit être activé et indépendant quand G4 est
`PASS`; son absence est légitime seulement avec G4 `NOT_APPLICABLE`. Chaque agent G1
requiert sa preuve native et l’empreinte G4 doit rester actuelle. Une identité runtime
authentifiée n'est exigée que si la mission demande explicitement une capacité qui
nécessite cette attestation; sinon la limitation runtime reste explicite et ne devient
pas une fausse preuve. `FAIL`, `BLOCKED`,
`NOT_RUN`, preuve absente ou état incohérent bloquent G5 technique. `PASS: g5-final`
exige en plus `human_validation=APPROVED`; sinon le statut final reste `PENDING`.
La validation humaine et toute livraison restent séparées.

L’empreinte compare le contenu du périmètre (`HEAD`, diff et objet du workspace). L’état
de l’index est contrôlé séparément pour détecter les entrées non fusionnées; un `git add`
sans changement de contenu ne modifie donc pas l’empreinte de contenu.
