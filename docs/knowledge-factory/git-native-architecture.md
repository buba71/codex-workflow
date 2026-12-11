# Architecture Git native des dépôts de connaissances

## Modèle retenu

Un topic est un dépôt Git indépendant, checkout directement dans `topics/<slug>` du hub local. Le dépôt parent ne versionne que la configuration et les index du hub ; il ignore les checkouts imbriqués. Le parent n’est donc pas un mono-dépôt de contenu.

Exemple validé par KM-01 :

| Topic du hub | Dépôt permanent |
|---|---|
| `engineering` | `engineering-knowledge` |
| `agentic-engineering` | `agentic-engineering-knowledge` |

Le script `scripts/persist-topics.sh` est un assistant de migration/restauration et de lint, pas le mécanisme de synchronisation.

## Conventions

- Le slug du hub est stable et correspond à un seul dépôt permanent.
- Le contenu du topic reste dans son dépôt ; le hub conserve seulement les métadonnées nécessaires à l’indexation (`wikis.json`, `_index.md`, `log.md`).
- Chaque dépôt de topic doit avoir un README décrivant son périmètre, sa structure, ses conventions et son mode de synchronisation ; utiliser [le template](README.template.md).
- Les branches, remotes, droits et règles de protection sont administrés par l’opérateur du dépôt.
- Toute restauration se termine par un lint et une comparaison avec la source attendue.

## Exclusions

Le parent ignore les checkouts de topics et la mémoire locale du hub :

```gitignore
topics/engineering/
topics/agentic-engineering/
topics/agent-memory/
```

Le contenu local non publiable reste exclu : `.env*`, credentials, clés privées, fichiers secrets, `.git/`, fichiers d’IDE et artefacts OS. Le lint peut créer `inbox/.processed/` avec `--fix` ; ce répertoire est machine-local et ne doit pas être publié.

Les fichiers de hub `agent-memory`, `wikis.json`, `_index.md` et `log.md` ne sont pas copiés dans les dépôts de topics.

## Synchronisation

1. L’opérateur crée/configure le dépôt privé du topic et son remote.
2. Le checkout local du topic est placé dans `topics/<slug>`.
3. Les changements de contenu sont commités et poussés depuis ce checkout indépendant.
4. Le hub est mis à jour séparément pour ses métadonnées ; il ne pousse pas le contenu du topic.
5. Après clone ou mise à jour, lancer le lint natif du wiki et vérifier le statut Git de chaque dépôt.

Il n’existe pas de copie périodique ou de `rsync` requis entre hub et dépôt : la synchronisation est celle de Git, dépôt par dépôt.

## Confidentialité

Les dépôts de connaissances sont privés par défaut. Ne jamais publier de secrets, credentials, mémoire personnelle du hub ou fichiers temporaires. Les exclusions Git réduisent le risque mais ne remplacent pas une revue avant commit. Le helper de migration effectue un scan de motifs de secrets avant lint ; ce contrôle est une barrière de migration, pas une garantie exhaustive.

Les remotes et tokens restent dans la configuration opérateur et ne doivent pas être documentés dans le dépôt.

## Restauration

Pour reconstruire un hub :

1. restaurer `wikis.json`, `_index.md` et `log.md` du hub ;
2. restaurer `agent-memory` uniquement depuis sa sauvegarde locale autorisée ;
3. cloner chaque dépôt privé dans le chemin correspondant `topics/<slug>` ;
4. vérifier que le slug et le dépôt correspondent ;
5. lancer le lint natif sur chaque topic ;
6. comparer le contenu restauré à la source ou au commit attendu ;
7. vérifier qu’aucun secret ni artefact local n’est présent.

La procédure exercée par KM-01 est représentée dans `scripts/persist-topics.sh restore` ; elle restaure séparément le hub, `agent-memory` et les deux dépôts de topics, puis vérifie les différences.
