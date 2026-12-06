# Historique

## Non publié

### Ajouté

- Lot 1, abonnements : saisie, modification, résiliation et reprise, suppression avec confirmation ; échéances de renouvellement et de fin de préavis sur le cadran et dans la liste ; totaux par mois et par an ; rappels en notifications locales, reprogrammés à chaque changement et à chaque ouverture ; données dans un fichier JSON, un fichier abîmé étant mis de côté.
- Squelette de l'appli : écran d'accueil avec le cadran des 60 prochains jours (vide), thème sombre « Roue », textes en français et en anglais.
- Calcul des jours restants avant une échéance et position d'une échéance sur le cadran (`lib/logic/due.dart`).
- CI : mise en forme, analyse, tests avec couverture des règles (95 % au moins), APK, recherche de secrets ; préversion pour Obtainium à chaque fusion sur `main`.
