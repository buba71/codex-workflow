# SF-01 / SF-02 — Contrat de manifeste et preuves

Le manifeste est une preuve de session, pas une identité runtime. Il est généré par
l’orchestrateur, initialisé à G0 et confirmé à G1. Une évolution de la liste des agents
est versionnée : un ajout porte une justification ; un retrait exige une requalification
et une validation humaine. Aucun manifeste ultérieur ne réécrit l’historique précédent.

## Champs obligatoires

Le format est une ligne `clé=valeur`, avec une ligne `activation=role|runtime_id|mission|execution_status|result|evidence_path` par agent. `execution_status` vaut `PENDING`, `RUNNING`, `COMPLETED` ou `BLOCKED`; `result` vaut `NOT_RUN`, `PASS`, `FAIL` ou `BLOCKED`.

- Identité : `manifest_version`, `task_id`, `pipeline`, `repo_root`, `branch`, `upstream`.
- Agents : `required_agents_g0`, `required_agents_g1`, `agents_version_g0`, `agents_version_g1`.
- Gates : `g0_status` à `g5_status`, `gate_evidence_g0` à `gate_evidence_g4`; chaque preuve porte `source=native-delegation`, `gate`, `task_id`, `pipeline` et `result` cohérents.
- Revue : `implementation_owner`, `qa_owner`, `reviewer_runtime_id`, `g4_fingerprint`.
- G3 : `g3_initial_status`, `g3_final_status`, `g3_transition_evidence` si un état initial `BLOCKED`, `FAIL` ou `NOT_RUN` devient `PASS`.
- G5 : `g5_technical_status`, `human_validation`, `g5_final_status`.
- Périmètre : une ou plusieurs options `--scope-path` de l’appel, hors manifeste et métadonnées.

Une activation peut être enregistrée `PENDING` ou `RUNNING` sans preuve de clôture G4.
Pour G5, chaque agent requis doit être `COMPLETED` avec `result=PASS`. Sa preuve native
référencée doit alors exister et contenir les valeurs cohérentes avec l’activation :
`source=native-delegation`, `role`, `runtime_id`, `mission` et `result=PASS`.
L’absence ou l’incohérence donne `BLOCKED`.

## Garanties techniques démontrées

Le contrôleur Bash vérifie effectivement la racine, le remote, la branche, l’upstream,
les livrables SF-03, les champs, les doublons, les identités distinctes, les preuves
présentes, les statuts de gates et l’empreinte SHA-256 du contenu et de l’état Git des
fichiers du périmètre. Il vérifie que l’empreinte G4 correspond à l’état courant ; une
modification ultérieure du périmètre invalide G5.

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

G5 technique émet `PASS: g5-technical` si G0–G4 sont `PASS`, chaque agent G1 est activé avec une
preuve native, le Reviewer n’est ni l’orchestrateur ni un owner d’implémentation/QA, et
l’empreinte G4 est actuelle. `FAIL`, `BLOCKED`, `NOT_RUN`, preuve absente ou état
incohérent bloquent G5 technique. `PASS: g5-final` exige en plus `human_validation=APPROVED`;
sinon le statut final reste `PENDING`. La validation humaine et toute livraison restent
séparées.

L’empreinte compare le contenu du périmètre (`HEAD`, diff et objet du workspace). L’état
de l’index est contrôlé séparément pour détecter les entrées non fusionnées; un `git add`
sans changement de contenu ne modifie donc pas l’empreinte de contenu.
