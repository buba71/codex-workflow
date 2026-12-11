# Opérations automatisables ultérieurement

KM-01 ne les implémente pas. Cette liste décrit les candidats sans modifier les agents, Quality Gates ni wikis existants.

## Git natif

- script de création d’un checkout de topic à partir d’un slug et d’un dépôt validés ;
- contrôle de concordance slug ↔ remote ↔ chemin ;
- vérification de statut, branche, remote et commit de chaque topic ;
- restauration reproductible depuis une liste de dépôts et de commits.

## Scripts de contrôle

- lint natif de tous les topics ;
- scan de secrets avant commit ou push ;
- contrôle des fichiers interdits et des checkouts imbriqués ;
- comparaison hub restauré ↔ source attendue.

## Skills natifs

- assistant guidé d’initialisation d’un nouveau topic ;
- aide à la restauration avec journal des opérations ;
- diagnostic des divergences de métadonnées et de contenu.

Ces candidats doivent rester explicites, réversibles et soumis à une revue opérateur. Le script historique `scripts/persist-topics.sh` peut servir de référence de comportement, pas de contrat d’API.
