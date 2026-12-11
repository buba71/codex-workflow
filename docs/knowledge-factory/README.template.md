# `<Nom du topic>`

## Finalité

Décrire en une phrase le savoir réutilisable conservé dans ce dépôt.

## Périmètre

- Inclus : `<types de connaissances>`
- Exclu : `<contenus conservés ailleurs>`

## Structure

```text
<repo>/
├── _index.md       # index du topic, si utilisé par le wiki
├── ...             # autres fichiers ou répertoires normés
└── README.md
```

## Conventions d’édition

Décrire le nommage, le format, le statut des entrées, la revue et le lint applicables.

## Synchronisation et restauration

Ce dépôt est indépendant du hub. Indiquer son slug de hub (`<slug>`), son remote opérateur et le commit de référence lors d’une restauration. Appliquer les règles communes de [l’architecture Git native](git-native-architecture.md).

## Confidentialité et exclusions

Ne pas publier de secrets, credentials, mémoire locale du hub ou artefacts machine. Les exclusions communes et leurs limites sont définies dans [l’architecture](git-native-architecture.md).

## Statut

- Statut : `<active|maintenance|archived>`
- Propriétaire opérateur : `<équipe ou rôle>`
- Dernière revue : `<YYYY-MM-DD>`
