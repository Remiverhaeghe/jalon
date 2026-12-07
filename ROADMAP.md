# Feuille de route

Cahier des charges complet : `D:\Projet_dev\_idees\jalon-cahier-des-charges.md`.

| Lot | Contenu | Livrable |
|---|---|---|
| 0 | Squelette, thème, cadran vide, CI, APK | Fait |
| 1 | Abonnements et contrats : saisie, renouvellement et préavis, rappels, totaux mensuel et annuel, suspension et résiliation | Fait |
| 2 | Entretien : périodicité en mois ou en kilomètres, dernier et prochain passage, historique, kilométrage, coûts | Fait |
| 3 | Garanties : date d'achat, durée, rappel de fin | Fait |
| A | Sauvegarde et restauration, coût annuel des entretiens, rappels réglables, suspension d'un abonnement | Fait |
| B | Calendrier, recherche et filtres, modèles, thème clair | Fait |
| C | Rappel au kilométrage, export CSV, champs d'échange JSON | Fait |
| D | Widget d'écran d'accueil (natif Android) | Fait |
| D bis | Coût et économie sur la durée : par mois, par an et sur 10 ans pour chaque abonnement ; pour un abonnement résilié, ce qu'on économise ; totaux sur 10 ans à l'accueil | Fait |
| E | Identité : vraie icône (adaptative), police Roue embarquée, choix du thème dans l'appli, captures fictives générées par workflow pour le README | Appli reconnaissable, README illustré |
| F | Facture en photo et notice (le champ `proof` est déjà dans le format), copiée dans le dossier de l'appli | Sélecteur d'image, miniature sur la fiche |
| G | Abonnements : « marquer payé » avec historique des paiements, hausse de prix notée avec son effet sur l'année, préavis proche (moins de 7 jours) en tête de l'accueil | Ce qui coûte de l'argent remonte en premier |
| H | Rappels : notification récapitulative le matin des jours chargés, export `.ics` vers l'agenda du téléphone | Moins de notifications, échéances dans l'agenda |
| I | Données : sauvegarde automatique dans un fichier du téléphone, échange JSON avec Home et Atelier (garanties des appareils) | Changement de téléphone sans perte, garanties reprises |
| J | Play Store : `docs/publication-play-store.md`, politique de confidentialité, fiche, test fermé de 12 testeurs pendant 14 jours | Publication possible |
| 5 | Version web installable pour l'iPhone, sans compte Apple Developer | Page installable |

## À prévoir

- Embarquer la police du thème Roue dans l'appli (aucun téléchargement à l'exécution) ; le thème utilise la police du système en attendant.
- Choix du thème dans l'appli (aujourd'hui il suit celui du téléphone).
- Icône de l'appli, avec une image qui représente vraiment une échéance.
- Captures d'écran sur données fictives, générées par un workflow, pour le README.
