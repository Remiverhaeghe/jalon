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
| E | Identité : vraie icône (adaptative), police Barlow embarquée, choix du thème dans l'appli, captures fictives générées par workflow pour le README | Fait |
| F | Facture en photo et notice (le champ `proof` est déjà dans le format), copiée dans le dossier de l'appli | Fait |
| G | Abonnements : « marquer payé » avec historique des paiements, hausse de prix notée avec son effet sur l'année, préavis proche (moins de 7 jours) en tête de l'accueil | Fait |
| H | Rappels : notification récapitulative le matin des jours chargés, export `.ics` vers l'agenda du téléphone | Fait |
| I | Données : sauvegarde et restauration par fichier (fait) ; échange JSON `jalon-echeances` avec Home et Atelier (fait, `docs/echange-jalon.md` ; reste à l'écrire côté Home et Atelier) | Changement de téléphone sans perte |
| P | Papiers d'un proche : pistes d'après les relevés, déclaration trimestrielle Caf (aide et rappel), résiliation écrite (faits) | Moins de démarches oubliées |
| Q | Courriers types (prélèvement contesté, frais, adresse), plafonds proposés, historique des déclarations, lecture d'un papier photographié (faits) | Moins de saisie |
| R | Suivi des démarches : démarches en cours à l'accueil, relance à 15 jours, journal, états, démarches types, fin de droits, délai de relance réglable (faits) | Rien ne traîne |
| S | Dossiers et coffre : sauvegarde des réglages, préparation MDPH, coffre d'identifiants, export d'un dossier en PDF (faits) | Dossiers prêts en un geste |
| T | Comptes : mois par mois, prélèvement qui change, factures d'une année sur l'autre, épargne proposée d'après des repères publics, objectifs d'épargne, récapitulatif Caf à copier (faits) | Voir où va l'argent |
| U | Bilans : carnet d'entretien, coût de la maison avec travaux et équipements anciens, contrats à regarder, démarche voiture, élément rempli depuis une facture photographiée (faits) | Voir ce que coûte la maison et la voiture |
| V | Accueil en trois niveaux, papiers attendus depuis plus de 2 mois, rappels par famille, aide au premier lancement, journal des plantages local, tests d'accessibilité, élément créé depuis une photo, recherche dans le texte des papiers, scan multipage avec recadrage (faits) | Accueil et sauvegarde mis à jour |
| W | Contrats (numéro, interlocuteur, coût par contrat), saisie rapide d'une ligne, à compléter, appareils avec prix et âge, échéances en PDF pour un aidant, visite guidée (faits) ; import d'un fichier agenda (fait) ; saisie à la voix, mode lecture seule, à faire | Bilans et formulaire mis à jour |
| X | Logements loués : loyers et dépenses par logement, travaux déductibles, lignes de la 2044, déficit foncier, micro ou réel, meublé (faits) ; à faire : export de la 2044 en PDF, rappel de déclaration en mai, lien avec les factures photographiées | Savoir quoi déclarer |
| W | Contrats (numéro, interlocuteur, coût par contrat), saisie rapide d'une ligne, à compléter, appareils avec prix et âge, échéances en PDF pour un aidant, visite guidée (faits) ; saisie à la voix, import d'un fichier agenda, mode lecture seule, à faire | Bilans et formulaire mis à jour |
| X | Logements loués : loyers et dépenses par logement, travaux déductibles, lignes de la 2044, déficit foncier, micro ou réel, meublé, fiche de l'année en PDF, rappel de déclaration à la date limite de la zone, dépense remplie d'après une facture photographiée (faits) | Savoir quoi déclarer |
| Y | Classeur du PC (`tool/classeur`, NAS simulé dans `D:\NAS`) : rangement automatique, doublons, à vérifier, manquants (fait) ; import du point du Classeur dans Papiers (fait) ; montants et émetteurs repris dans les éléments, à faire | Papiers tenus sans saisie |
| J | Play Store : `docs/publication-play-store.md`, politique de confidentialité, fiche (faits) ; test fermé de 12 testeurs pendant 14 jours et envoi dans la console, à faire par toi | Dossier prêt |
| 6 | Papiers : un dossier par personne, papiers attendus (fiche de paie, avis d'impôt, quittance, chèque énergie…), ce qui manque mois par mois, à-faire (demander, payer, rendez-vous, contrat à revoir), photo du papier. Contrôle des bulletins (taux, primes, congés, minimum et congés d'ancienneté Syntec) : logique, saisie et affichage faits (écran Contrôle de paie) ; recherche partout faite | Faits : dossiers, manques, à-faire, photo |
| 7 | Verrou de l'appli par code, sauvegarde chiffrée par mot de passe (papiers compris) | Fait, avec l'empreinte digitale et le chiffrement des photos au repos (clé dans le Keystore) |
| K | Relevés de compte : lecture CSV et PDF, familles de dépenses, abonnements repérés, écran « Relevés », dossier chiffré à déposer sur le téléphone (`docs/releves-pc.md`) (faits) | Fait |
| 5 | Version web installable pour l'iPhone, sans compte Apple Developer | Fait ; à activer : Pages (Settings, Pages, source « GitHub Actions ») |

## À prévoir

- Captures dans le README : les images de `docs/captures` n'existent qu'après la première fusion sur main ; ajouter alors le tableau d'images.
