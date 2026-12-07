# Historique

## Non publié

### Ajouté

- Lot 5 : version web installable sur l'iPhone depuis Safari (données dans le navigateur, cache hors ligne, publiée sur GitHub Pages sous `/jalon/`) ; sans notification, widget ni photo, l'export `.ics` apporte les rappels dans l'agenda. Le rangement choisit fichiers ou navigateur à la compilation (`lib/platform`).
- Lot J : liste à cocher de publication sur le Play Store, texte de la fiche, tableau du formulaire « Sécurité des données » et politique de confidentialité.
- Lot F : photo d'une facture ou d'une notice sur la fiche (appareil photo ou galerie du système, sans permission), copiée dans le dossier de l'appli, miniature qui s'ouvre en grand ; effacée avec l'élément. Une sauvegarde ne contient que le nom du fichier, pas l'image.
- Lot I : la sauvegarde part en fichier JSON par la feuille de partage et se restaure depuis un fichier choisi (sélecteur d'Android, sans permission de stockage), en plus du presse-papiers.
- Lot H : les échéances partent vers l'agenda du téléphone en fichier `.ics` (feuille de partage, sans réseau) ; trois rappels ou plus au même moment donnent une seule notification récapitulative, une ligne par échéance.
- Lot G : « Marquer payé » sur un abonnement (paiement noté dans l'historique, au montant courant) ; « Le prix a changé » garde l'ancien montant et chiffre l'écart par paiement et par an ; la fin d'un préavis dans les 7 jours passe en tête de l'accueil.
- Lot E : icône de l'appli (cadran et trois formes, adaptative, dessinée par `tool/dessiner_icone.py` et générée en CI), police Barlow embarquée, choix du thème (comme le téléphone, clair, sombre) rangé dans `settings.json`, workflow Captures (écrans sur données fictives, recommités dans `docs/captures` à chaque fusion sur main).
- Lot D bis : coût d'un abonnement par mois, par an et sur 10 ans sur sa fiche ; pour un abonnement résilié, l'économie par mois, par an et sur 10 ans ; à l'accueil, le total sur 10 ans et la ligne « Résiliations » (économie par an et sur 10 ans). Projection à prix constant.
- Lot D : widget d'écran d'accueil Android (les cinq prochaines échéances, forme et couleur de la famille, temps restant recalculé par le widget tous les quarts d'heure) ; l'appli écrit `widget.json` à chaque changement, sans réseau ni plugin.
- Lot C : relevé du compteur d'un entretien (échéance du jour quand il reste moins de 1 000 km avant le prochain passage au kilomètre, texte « encore N km » ou « N km de dépassement ») ; export CSV pour tableur (point-virgule, montants à la virgule, formules neutralisées) par le presse-papiers ; échange JSON : champs `odometerKm`, `odometerOn` et `proof` conservés dans la sauvegarde.
- Lot B : calendrier mensuel (formes par jour, détail du jour touché, tous les renouvellements d'un abonnement) ; recherche par nom ou note et filtre par famille sur l'accueil ; modèles de création (abonnements, entretiens, garanties) ; thème clair qui suit celui du téléphone.
- Lot A : sauvegarde et restauration par le presse-papiers (JSON, sans réseau ni autorisation) ; coût annuel moyen des entretiens d'après les coûts de l'historique ; jours de rappel réglables par élément ; suspension d'un abonnement jusqu'à un jour de reprise (hors totaux, renouvellement décalé).
- Lots 2 et 3 : entretien (rythme en mois et en kilomètres, historique des passages avec coût et kilométrage, « marquer fait », retard affiché en J+n) et garanties (achat, durée, fin calculée, rappels à 30 et 7 jours) ; choix de la famille à l'ajout ; mise de côté d'un entretien ou d'une garantie.
- Lot 1, abonnements : saisie, modification, résiliation et reprise, suppression avec confirmation ; échéances de renouvellement et de fin de préavis sur le cadran et dans la liste ; totaux par mois et par an ; rappels en notifications locales, reprogrammés à chaque changement et à chaque ouverture ; données dans un fichier JSON, un fichier abîmé étant mis de côté.
- Squelette de l'appli : écran d'accueil avec le cadran des 60 prochains jours (vide), thème sombre « Roue », textes en français et en anglais.
- Calcul des jours restants avant une échéance et position d'une échéance sur le cadran (`lib/logic/due.dart`).
- CI : mise en forme, analyse, tests avec couverture des règles (95 % au moins), APK, recherche de secrets ; préversion pour Obtainium à chaque fusion sur `main`.
