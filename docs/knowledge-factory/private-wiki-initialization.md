# Initialiser un wiki privé pour un nouveau projet

Cette procédure applique l’architecture de [KM-01](git-native-architecture.md). Elle ne crée pas automatiquement le dépôt GitHub.

1. Choisir un slug stable et le nom du dépôt permanent ; vérifier qu’ils ne sont pas déjà utilisés.
2. Créer le dépôt privé avec l’opérateur habilité, puis activer les protections et l’accès minimal requis.
3. Initialiser le contenu du topic avec [README.template.md](README.template.md), l’index et les conventions du projet.
4. Créer le checkout local du dépôt dans `topics/<slug>` du hub.
5. Ajouter uniquement l’entrée de métadonnées du topic dans `wikis.json`, `_index.md` et, si nécessaire, `log.md` du hub.
6. Vérifier les exclusions du parent et l’absence de secrets, `agent-memory` ou fichiers machine dans le topic.
7. Lancer le lint natif du wiki et corriger les erreurs critiques.
8. Committer et pousser le dépôt du topic ; committer séparément les métadonnées du hub.
9. Tester une restauration depuis le dépôt distant et noter le commit de référence.

## Contrôle de sortie

- [ ] dépôt privé créé par un opérateur habilité ;
- [ ] slug, chemin et dépôt concordants ;
- [ ] README issu du template et adapté ;
- [ ] hub et topic restent deux dépôts Git distincts ;
- [ ] lint passé ;
- [ ] restauration vérifiée ;
- [ ] aucune donnée confidentielle ou mémoire locale publiée.
