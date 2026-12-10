# SF-01 / SF-02 — Activation et indépendance des agents

## Intent

Renforcer le workflow Software Factory afin que les rôles obligatoires soient effectivement déclenchés, que chaque délégation laisse une preuve exploitable, que le Reviewer soit distinct de l’implémentation et que G5 soit refusé dès qu’une preuve obligatoire est absente, incohérente ou obsolète.

Le contrôle doit compléter SF-03 sans modifier son contrat ni rejeter les modifications locales compatibles.

## Goals

- Définir un manifeste versionné de session contenant les rôles requis, les activations effectives, les identifiants runtime, les missions, les résultats et les preuves de gates.
- Valider déterministiquement la cohérence du manifeste et son rattachement au dépôt, au workspace, à la branche, au commit de base et au diff revu.
- Refuser G5 si un agent obligatoire manque, si son activation ou son résultat n’est pas prouvé, si le Reviewer est l’orchestrateur ou a participé à l’implémentation/QA, ou si le diff a changé après G4.
- Tester des scénarios conformes et non conformes, dont un scénario avec de véritables sous-agents.
- Distinguer dans la documentation la conformité déclarée du manifeste et la preuve technique réellement observable par le runtime.

## Non-goals and anti-goals

- Ne pas créer de système d’identité ou d’ACL runtime : le script ne peut vérifier que les identifiants et les artefacts qui lui sont fournis.
- Ne pas prétendre prouver qu’un runtime externe a réellement exécuté une mission si ce runtime ne fournit pas de journal signé ou d’API vérifiable.
- Ne pas remplacer le Reviewer par l’orchestrateur ; si la délégation native est impossible, G4 est `BLOCKED`.
- Ne pas refondre SF-03, les profils d’agents ou les Quality Gates existants au-delà des raccordements nécessaires.
- Ne pas commit, push, publier ou modifier les fichiers locaux préexistants.

## Constraints

- Le dépôt reste stack-neutral et Bash/Git sont les primitives disponibles.
- Le workspace courant `/home/david/workspace/codex-workflow` est obligatoire pour l’implémentation.
- Les workspaces temporaires sont réservés aux fixtures de test.
- Le format doit être suffisamment simple pour être généré par un orchestrateur et inspecté sans dépendance externe ; le contrôle peut utiliser un fichier manifeste structuré et des fichiers de preuves explicites.
- G5 n’est autorisé que si tous les gates requis sont `PASS`, avec validation humaine séparée.

## Approaches

1. **Contrat documentaire seul** — simple, mais incapable de bloquer techniquement G5 ou de détecter un diff modifié.
2. **Contrôleur Bash séparé de SF-03 avec manifeste déterministe** — retenu : il réutilise Git et les préflights existants, est testable sans dépendance et limite le changement à un contrôle ciblé.
3. **Broker/runtime d’exécution signé** — plus fort techniquement, mais hors périmètre et indisponible dans ce dépôt stack-neutral.

## Design retenu

Ajouter un contrôle déterministe séparé de `scripts/sf-preflight.sh`, appelé pour `g5`, qui reçoit les attentes de l’adapter et un manifeste de session. Le manifeste comporte notamment : `task_id`, `pipeline`, `required_agents`, une entrée par activation avec `role`, `runtime_id`, `mission`, `status`, `execution_evidence`, `result`, `workspace`, `diff_identity`, `implementation_owner`, `qa_owner`, et une section `gates` avec les preuves G0–G4.

Le contrôleur recalculera l’identité du dépôt et du diff depuis Git, vérifiera que les champs obligatoires sont présents et cohérents, exigera une activation distincte pour chaque rôle requis, interdira `orchestrator` comme identité d’un agent requis, et exigera pour le Reviewer une identité distincte des owners d’implémentation et QA ainsi qu’une correspondance exacte avec le diff observé. La preuve G4 devra référencer la même empreinte de diff que celle recalculée au moment du contrôle G5 ; toute modification intermédiaire donnera `BLOCKED`.

Le contrôleur ne déclarera pas qu’un agent a réellement tourné sur la seule base d’un texte auto-déclaré. Une preuve native de délégation est obligatoire. La documentation et la sortie du contrôle distingueront : (a) manifeste conforme, (b) preuve runtime native fournie et vérifiable comme artefact, (c) garantie technique réellement démontrée par les contrôles Git, et (d) limitation lorsque l’authenticité ou l’exécution externe ne peut pas être vérifiée par le dépôt. En l’absence de preuve native, le statut obligatoire sera `BLOCKED`, même si les champs déclaratifs sont cohérents.

L’empreinte couvre l’état Git complet du périmètre de la tâche : fichiers suivis, staged, unstaged et fichiers non suivis explicitement inclus. Les modifications préexistantes hors périmètre et les métadonnées de validation sont exclues par une liste de périmètre figée et tracée. Le snapshot G4 est pris après validation QA ; toute modification ultérieure d’un fichier du périmètre invalide les preuves concernées.

La liste des agents est initialisée à G0 et confirmée à G1. Toute évolution est versionnée : un ajout doit être justifié et tracé ; le retrait d’une obligation impose une requalification et une validation humaine ; aucune modification n’est rétroactive.

## Acceptance criteria

- Un agent obligatoire non déclenché est refusé avec `BLOCKED`.
- Un Reviewer remplacé par l’orchestrateur est refusé avec `BLOCKED`.
- Un Reviewer ayant participé à l’implémentation ou à la QA est refusé avec `BLOCKED`.
- Un diff modifié après G4 est refusé avec `BLOCKED`.
- Un manifeste conforme, relié à des preuves d’exécution et à un diff inchangé, passe le contrôle G5.
- Les erreurs indiquent la preuve manquante ou incohérente et n’émettent jamais `PASS: g5`.
- Les tests conservent les scénarios SF-03 et ajoutent les scénarios SF-01/SF-02 sans modifier les fichiers locaux hors périmètre.
- Le Reviewer indépendant est effectivement déclenché après implémentation et QA ; son identité, sa mission, son workspace et son résultat sont consignés.

## Remaining builder decisions

- Choisir un encodage texte minimal compatible avec les outils présents, sans dépendance non déclarée.
- Choisir la méthode de calcul d’empreinte du diff en réutilisant Git et documenter précisément la base/head.
- Définir les fixtures et le protocole de lancement des vrais sous-agents dans les tests d’intégration, sans confondre leur rapport avec une preuve runtime indépendante.

