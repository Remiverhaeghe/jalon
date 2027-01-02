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
| V | Journaux séparés déposés sur le PC (erreurs, détail, réseau, données, état, rapport, plantages) ; Accueil en trois niveaux, papiers attendus depuis plus de 2 mois, rappels par famille, aide au premier lancement, journal des plantages local, tests d'accessibilité, élément créé depuis une photo, recherche dans le texte des papiers, scan multipage avec recadrage (faits) | Accueil et sauvegarde mis à jour |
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

## File validée le 16 décembre 2026

Dans l'ordre, une PR par lot ou par paire de lots proches (17 à 36 ajoutés le même jour) :

1. (fait) Bailleur, bail et quittances : fiche du bail par logement, quittance du mois en PDF, révision du loyer à l'IRL à la date anniversaire (rappel annuel, lettre au locataire), régularisation des charges (lettre au locataire), dépôt de garantie
2. (fait) Bailleur, rendement : rendement brut et net, vacance locative, attestation d'assurance du locataire à redemander
3. (fait) Loyers mois par mois : loyer coché reçu, retard au 10 du mois, lettres de relance et de mise en demeure, loyers de l'année repris pour la 2044
4. Export pour le comptable : recettes et dépenses par logement en CSV et PDF, factures jointes dans un dossier chiffré (fait)
5. Classeur et échéances : montants et émetteurs du Classeur repris dans les abonnements (fait), fichier `jalon-echeances` lu par Home et Atelier
6. Tuiles chiffrées comme dans Home : bilans, logements loués, relevés de compte (fait)
7. Impôts du foyer : déclaration, acomptes, taxe foncière, avis d'impôt manquant (fait, sauf les acomptes mensuels du prélèvement à la source)
8. Voiture complète : contrôle technique (4 ans puis 2 ans), Crit'Air, pneus, carnet de pleins et coût au km (fait)
9. Pièces d'identité : fin de validité, rappel 3 mois avant, pièces à fournir (fait)
10. Papiers gérés pour quelqu'un : dossier à part, rappels marqués, export PDF du dossier (fait : rappels marqués du nom, pièces d'identité dans le PDF)
11. Compteurs de la maison : relevés d'eau, d'électricité et de gaz, consommation, fuite repérée (fait)
12. Santé et animaux : rendez-vous qui reviennent, ordonnances à renouveler (rappel par enfant dans ses papiers, fait), vétérinaire et vaccins (fait : huit modèles d'entretien, un groupe par personne ou animal)
13. Budget du foyer : dépenses rapportées aux revenus, part par famille, objectif d'économie
14. Garanties et SAV : lettre de SAV avant la fin de garantie, suivi de la réparation, garantie légale
15. Sauvegarde automatique vers le PC, une fois par semaine (fait : clé de récupération, envoi à l'ouverture)
16. Mode lecture seule pour un proche, saisie à la voix (nouvelle dépendance à accepter)
17. Assurances : habitation, auto et emprunteur, franchise et plafonds de chaque contrat, comparaison à l'échéance, rappel de la loi Hamon (résiliation après un an)
18. Énergie : changement de fournisseur comparé au tarif réglementé, rappel de la fin d'une offre à prix fixe
19. Prêts immobiliers : tableau d'amortissement, capital restant, intérêts de l'année repris dans la 2044, rappel de renégociation
20. Diagnostics des logements loués : DPE, électricité, gaz, plomb, amiante, ERP, avec leur fin de validité et le DPE minimum pour louer (G interdit à la location depuis 2025)
21. Travaux d'un logement sur plusieurs années : historique par logement, déficit reporté suivi année par année
22. Entretien obligatoire du bailleur : chaudière chaque année, ramonage, détecteur de fumée, attestations à garder
23. Abonnements oubliés : paiement qui revient dans les relevés sans élément Jalon, proposé à l'ajout
24. Hausse de prix repérée sur un relevé de compte : changement de prix noté seul sur l'abonnement
25. Résiliation guidée : préavis, lettre, envoi en recommandé électronique ou papier, suivi jusqu'au dernier prélèvement
26. Calendrier de l'année : vue annuelle des grosses dépenses (taxe foncière, assurances, entretien) pour lisser le budget (fait : écran Budget de l'année ; taxe foncière des logements loués, acompte du prélèvement à la source et mise de côté mensuelle ajoutés)
27. Provisions mensuelles : montant à mettre de côté chaque mois pour couvrir les dépenses annuelles à venir (fait : dans le Budget de l'année)
28. Widget d'écran d'accueil enrichi : prochaine échéance, loyers du mois reçus, papiers manquants
29. Recherche par la voix et par photo d'un document dans les papiers rangés
30. Partage d'un élément ou d'un dossier en PDF chiffré avec un proche
31. Historique des prix d'un abonnement en courbe, avec l'inflation du moment pour comparer
32. Contrat de travail et fiche de paie : congés restants, ancienneté, rappel de l'entretien annuel
33. Retraite : relevé de carrière à vérifier, trimestres par année, rappel des points à corriger
34. Dons et crédits d'impôt : reçus fiscaux rangés, total de l'année pour la déclaration (dons, emploi à domicile, garde d'enfant) (fait : écran par année et par profil, case de la 2042, avantage estimé ; reçu en photo lu pour remplir le montant)
35. Archivage : durée de conservation de chaque papier (factures, avis d'impôt, bulletins de salaire), papiers à jeter ou à archiver
34. Dons et crédits d'impôt : reçus fiscaux rangés, total de l'année pour la déclaration (dons, emploi à domicile, garde d'enfant)
35. Archivage : durée de conservation de chaque papier (factures, avis d'impôt, bulletins de salaire), papiers à jeter ou à archiver (fait : durée affichée sous chaque papier ; liste d'ensemble et retrait en un geste faits)
36. Tableau de bord du foyer : une page de chiffres clés (dépenses fixes, loyers, papiers, échéances du mois) à partager en PDF
37. Déchiffrer une sauvegarde sur le PC avec la clé de récupération (fait)
38. Alerte quand l'envoi hebdomadaire est en retard (fait)
39. Fiche d'urgence en PDF pour un proche (fait)
40. Résumé du dimanche : échéances des 30 jours (fait : échéances, loyers en retard et papiers attendus)
41. Reporter un rappel, heures calmes (fait : heure des rappels au choix, report des rappels d'un élément)
42. Fin de promotion : prix qui change après N mois (fait : prix appliqué à l'ouverture, rappel avant la fin)
43. Bailleur : états des lieux avec photos et PDF (fait : entrée et sortie pièce par pièce, comparaison, PDF)
44. Bailleur : départ d'un locataire (préavis, restitution du dépôt avec pénalité de retard, relocation : durée de vacance et loyer non perçu : fait)
45. Bailleur : copropriété (fait : appels de fonds payés comptés en charges, assemblées ; charges récupérables via la régularisation)
46. Bailleur : taxe foncière par logement (fait : montant, variation, part des loyers)
47. Voiture : coût total au kilomètre (fait)
48. Sinistres : déclaration, chronologie, photos et PDF joints (fait)
49. Remboursements de santé : reste à charge (fait)
50. Bilan de l'année en PDF (fait)
51. Travaux et garanties transmis à Atelier et Home (fait : fichier jalon-echeances, lu par Atelier pour les garanties et par Home pour l'entretien)
52. Ajout par photo d'un courrier (fait : fournisseur, montant, date, préavis, rythme, reconduction proposés)
53. Ajout par partage depuis une autre appli (fait : texte, PDF et image partagés, famille au choix, formulaire prérempli)
54. Lecture d'un contrat PDF : durée, préavis, reconduction (fait : préavis, rythme, engagement et reconduction proposés à la création)
55. Import d'un agenda ICS (déjà fait)
56. Simulateur « et si je résilie » (fait : économie, date d'arrêt et préavis)
57. Contrats à renégocier (déjà fait)
58. Comparaison d'une année à l'autre (déjà fait pour les factures)
59. Objectifs d'épargne (déjà fait)
60. Courses de l'entretien (fait : fournitures par entretien, liste des 30 prochains jours, copie)
61. Famille et enfants (fait : date de naissance d'un proche, calendrier vaccinal, visites obligatoires et bilans dentaires, dépenses par profil ; démarches de l'âge)
62. Voyages (fait : destination, dates, voyageurs, compte à rebours, alertes de pièce d'identité ; liste « avant de partir » cochable, abonnements mis en pause jusqu'au retour)
63. Fin de vie des équipements (fait : durée de vie attendue, fiche, échéance et rappel)
64. Apparence : thème, taille du texte, langue (fait)
65. Synchronisation téléphone et web par le PC (choix : fusion manuelle chiffrée par le PC, web sur le Wi-Fi de la maison ; fait : date d'enregistrement, fusion, récepteur du PC et bouton sur le téléphone ; web faite par la page servie depuis le PC ; suppressions propagées ; papiers et réglages ajoutés quand ils manquent ; photos et pièces jointes ajoutées ; démarches fusionnées sans perte ; reste la fusion fine des dossiers et papiers)
66. Journal des modifications d'un élément (fait : nom, montant, échéance, préavis, rythme, arrêt, pause ; passages d'entretien faits ; reste les renouvellements groupés)
67. Profils et navigation en onglets (maquettes validées ; faits : propriétaire par élément, proches, sélecteur de l'accueil et filtrage des éléments ; faits aussi : dossiers de papiers par profil ; faits aussi : cinq onglets, Maison, Plus et Paramètres avec mentions légales ; faits aussi : icône roue, écran de lancement, marque des PDF et des écrans vides ; faits aussi : nom de l'utilisateur demandé au départ, proche créé d'office à l'import et papier à deux noms rangé chez les deux ; faits aussi : carte grise, contrôle technique, PEA, compte-titres, PEE, PERCO et PER lus à l'import ; reste le filtrage des relevés, des illustrations propres à chaque écran vide, l'icône et les états vides)
67. Profils et navigation en onglets (maquettes validées ; faits : propriétaire par élément, proches, sélecteur de l'accueil et filtrage des éléments ; faits aussi : dossiers de papiers par profil ; faits aussi : cinq onglets, Maison, Plus et Paramètres avec mentions légales ; faits aussi : icône roue, écran de lancement, marque des PDF et des écrans vides ; faits aussi : nom de l'utilisateur demandé au départ, proche créé d'office à l'import et papier à deux noms rangé chez les deux ; faits aussi : « Ajouter un proche » en nom, prénom et lien, et contacts (banque, locataire, bailleur, professionnel) qui ont une fiche sans trier les papiers ; reste le filtrage des relevés, des illustrations propres à chaque écran vide, l'icône et les états vides)
68. Aide à la déclaration : toutes les cases de l'année (2044, 2042, 5ND, 7UF, 7DB, 7GA) en une page à imprimer (fait)
69. Reçus fiscaux et budget de l'année : reçus de dons, d'emploi à domicile et de garde par année et par profil, lecture d'un reçu en photo, rappel de fin d'année, export CSV avec totaux par famille ; budget des grosses dépenses, mise de côté mensuelle, taxe foncière et acompte de prélèvement à la source (fait ; reste l'estimation du taux d'après l'avis d'imposition)
70. Impôts : écran réunissant déclaration, reçus et budget, alerte de ce qui manque avant de déclarer, dossier du comptable en PDF chiffré (fait)
71. Export CSV des relevés bancaires lus (fait)
72. Relevés par banque et par compte : dossiers par banque détectée, nom de compte, mois manquants, doublons possibles, zoom des PDF (fait)
73. Rapprochement des loyers et des dépenses de logement avec les relevés (fait : loyers reçus ; taxe foncière, assurance, syndic et agence proposés comme dépenses)
74. Bailleur : calendrier des échéances, déficit foncier reportable sur dix ans, carte d'accueil des logements, contrôle de l'acompte d'impôt (fait)
75. Papiers : anciennes versions gardées au remplacement, doublons hors relevés, dossier de location, import enchaîné (fait)
76. Accueil : carte « cette semaine », « Organiser l'accueil » (ordre et masquage), santé de l'appli, rappel de conservation (fait)
77. Rappels : pause vacances, heure propre à chaque échéance (fait)
78. Sauvegarde : aperçu de l'avant et de l'après avant une restauration (fait)
79. Diagnostic de lecture PDF : mot de passe, structure inconnue, illisible (fait ; reste un test de bout en bout par banque, après un nouveau journal)
80. Profil en lecture seule et partage d'une fiche sans Internet (à cadrer : touche tous les écrans)
81. Virements entre ses comptes écartés de l'analyse, épargne nette (fait)
82. Reste à dépenser par jour, barres mois par mois, liste « À classer » (fait)

## À prévoir

- Captures dans le README : les images de `docs/captures` n'existent qu'après la première fusion sur main ; ajouter alors le tableau d'images.

## Série du 27 décembre 2026

Une PR par lot, dans l'ordre : A revenus et prévisions, B alertes, C épargne, D documents, E foyer, F solidité, G analyse plus fine, H budgets, I crédits, J contrats et maison, K sécurité, L saisie, M accueil, N patrimoine, O retraite, P impôts, Q location, R proches, S données.

- A. Revenus et prévisions : salaire et entrées régulières repérés avec leur jour, paie attendue comptée dans le reste et le découvert prévu, courbe du solde jour par jour (logique faite, courbe d'écran à venir)
- B. Alertes : montant hors de l'ordinaire, double prélèvement, prix en hausse et découvert proche, montrés à l'accueil (notifications et réglage de l'heure à venir)
- C. Épargne : objectif rempli par l'épargne détectée, feu par mois face au prévu, projection à douze mois au rythme réel
- D. Documents : bilan de l'année, pistes pour l'impôt et dossier de prêt en PDF depuis les relevés
- E. Foyer : avances entre proches avec partage à deux et vue par profil (le suivi à deux de qui doit combien se fait par ces mêmes avances)
- F. Solidité : un test de parcours des relevés (virement, salaire, prix, découvert, prêt) et des écrans récents contrôlés à police 2x et sur les cibles tactiles
- G. Analyse : comparaison avec l'an dernier, mois type, mois qui sortent du lot et pics saisonniers
- H. Budgets : plafond proposé d'après les trois derniers mois, report du mois précédent, dépenses par semaine, objectif d'épargne avec échéance
- I. Crédits : prêts rangés avec mensualité, reste dû et intérêts, simulation de remboursement anticipé et de rachat ; alerte de rachat quand le taux dépasse le marché (taux réglable), lecture de l'offre de prêt (frais de dossier, fin d'assurance emprunteur) et « Ce que ça me coûte » (crédits, placements, banque, comparé à l'an dernier) ; notification de fin d'assurance et lecture des relevés PEA, CTO, PEE, PERCO à faire
- J. Contrats : liste « À renégocier » (prix en hausse, promotion qui finit) avec le gain par an ; le coût de la voiture au kilomètre existait déjà ; le coût au mètre carré de la maison et l'alerte garantie-panne restent à faire
- K. Sécurité : réglage « Masquer les montants » ; verrouillage de l'écran relevés seul, sauvegarde automatique avec rond d'état et test de restauration à faire
- S. Transparence : écran « Ce que l'appli garde » dans Plus ; export complet, effacement d'un dossier à faire
- M. Accueil : carte « cap du mois » (reste par jour avec feu) ; le résumé du dimanche, la semaine et la roue de l'année existaient déjà ; note de santé financière et frise des dix jours non faites (déjà couvertes par la semaine)
- N. Patrimoine : comptes et placements saisis, disponible ou bloqué, total et net après crédits ; courbe du patrimoine et objectif à venir
- O. Retraite : écran de saisie (revenu, pension estimée, années, épargne) avec taux de couverture, écart, capital et versement mensuel ; lecture d'une simulation papier et rappel annuel à faire
- P et Q : déjà couverts par le calendrier fiscal, l'acompte, le bilan fiscal, les baux, quittances, révisions et rendements ; reste l'estimation de l'impôt et la comparaison des avis
- P. Impôts : estimation de l'impôt (barème 2026, revenus 2025) ; comparaison des avis d'une année à l'autre à faire
- N (suite). Courbe du patrimoine net mois par mois ; objectif de patrimoine à faire
- K (suite). La sauvegarde automatique avec son rond d'état existait déjà ; « Tout tester » relit maintenant la sauvegarde (test de restauration)
- S (suite). Export CSV des saisies à la main depuis le patrimoine ; effacement d'un dossier à faire
- N (fin). Objectif de patrimoine net avec barre de progression ; notifications des alertes et rappel annuel de la retraite écartés : ils demandent une tâche de fond que l'appli ne lance pas hors ouverture
- A (fin). Courbe du solde jour par jour sous la prévision de découvert
- P (fin). Comparaison des avis d'impôt d'une année à l'autre
- S (fin). L'effacement d'un dossier existait déjà (écran du dossier)
- L. Scan de ticket, dictée, widget « reste par jour » et raccourci d'accueil : non faits, ils demandent du natif Android à essayer sur un téléphone ; un widget montrerait aussi des montants sur l'écran d'accueil
- L (partie). Widget : cap du mois en tête du widget d'accueil, masqué avec les montants ; scan de ticket, dictée et raccourci d'accueil non faits (natif à essayer sur téléphone)
- Suite du 27 décembre. Bilan de l'année lue (entrées, sorties, épargne, écart avec l'an dernier) ; budgets par famille, avances à deux et préavis de fin de contrat existaient déjà
- Icônes des familles de budget : un dessin par famille dans les budgets, les alertes, la répartition et le choix d'une famille
- Ma situation (ex-« Mon argent ») : écran d'ensemble en quatre rubriques avec un feu global
- Contrôle des relevés : doublons possibles et mois manquants
- Dépenses de tous les jours : paiements à venir, petites fuites, commerçants en tête
- Prévision du solde sur trente jours
- Frise des mois lus : une pastille par mois
- Coût de la maison au mètre carré
- Verrouillage de l'écran des relevés seul
- Rappel avant un gros paiement
- Argent confié par un proche : à rendre, sorti du patrimoine net
- Réserve d'épargne dans le cap du mois
- Raccourcis d'appui long : Ajouter et Dicter
- Avis d'impôt importé : année, revenu, impôt et revenu de référence repris sans saisie
- Réglages : « Tout effacer » pour repartir à zéro après des essais
- Raccourci Scanner et tuile « Masquer les montants »
- Remplissage automatique : bulletins de salaire et pièces d'identité repris à l'import (fait) ; à venir : factures et contrats, assurance vie, retraite, taxe foncière, et liens entre papiers et comptes (salaire sur le compte courant, loyers, impôts).
- Lot B : salaire relié au relevé (fait) ; à brancher sur les écrans de loyers et d'impôts.
- Lot V : liste « Déménagement » (fait) ; à venir : voyage et validité des papiers d'identité.
- Lot « Où placer mon argent » : simulation de placement du compte courant (fait) ; à venir : relevé de PEE ou de titres pour mettre les valeurs à jour.
- N. Évolutions de fin 2026 (faits) : placement et diversification, projection à dix ans, épargne de précaution, plafonds et dates clés, impôt économisé par un PER, contrôle bulletins et avis, dossier de prêt, capacité d'emprunt, fiche « Où est mon argent », rappel de la clause bénéficiaire, abonnements en double, réserve des paiements annuels, frais bancaires, garantie biennale et décennale. Existaient déjà : prix en hausse, coût de la maison au mètre carré et de la voiture au kilomètre, déménagement et décès, reçus fiscaux, dépenses par profil, résumé du dimanche, recherche. À faire : lecture des relevés PEE, PERCO et PEA et du décompte de mutuelle (en attente d'exemples), courbe par lieu, lien crédit et logement loué
- Fin décembre 2026 (faits) : import d'un mail `.eml`, grille des papiers par sujet, sorte et année, papiers anciens rappelés, sous-dossiers par sujet, sorte et année sur le PC, dépôt de papiers sur le PC avec dossier d'historique après rangement et carte d'accueil « À récupérer », minimum de la convention Syntec face au salaire, mode démonstration sur foyer fictif, « Mes droits » Syntec face au Code du travail avec liens vers les sources. À faire : droits comparés aux bulletins, alertes d'ancienneté, autres conventions, sous-dossiers de `a-envoyer`, alertes de papiers anciens étendues, relecture de sécurité du pont PC.

## Lot du 30 décembre 2026

- PDF général : un scan de plusieurs papiers à la suite est coupé en un PDF par papier à l'import par lot, d'après la sorte lue page par page (`lib/logic/pdf_split.dart`, `lib/storage/pdf_split.dart`) ; à faire : rattacher à un papier les pages sans en-tête par l'émetteur et proposer un déplacement de page à la main

## Lot du 31 décembre 2026

- Espace utilisé : écran de la place prise par les papiers (voyant, types, plus gros fichiers, papiers dont la garde est finie), carte d'accueil au-delà de 1 Go, ligne dans « Santé de l'appli » (fait) ; PDF scannés allégés à l'import (fait) ; doublons fusionnés (fait) ; archivage au PC par papier (fait) ; à faire : archivage en lot, restes d'import
