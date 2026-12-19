# Décisions

Une entrée datée par choix qui ne se devine pas en lisant le code. Une décision qui change ajoute une entrée, les anciennes ne sont pas réécrites.

## 2026-12-06 : un seul noyau pour trois usages

Contexte : abonnements, entretien et garanties ont tous un élément, une échéance, un rappel et un historique.
Décision : un modèle commun, avec un onglet et des champs propres par famille, plutôt que trois applis ou trois écrans séparés.
Écarté : une appli par usage (trois dépôts à tenir pour un même besoin) ; une liste de tâches générique (elle perd les montants et les périodicités).

## 2026-12-06 : téléphone seul, aucune autorisation réseau

Contexte : les données sont personnelles (contrats, factures) et il n'y a pas de NAS pour le moment.
Décision : Flutter, stockage et rappels en local, pas de permission `INTERNET`. Une synchronisation viendra plus tard, seulement si un serveur est là.
Écarté : Symfony sur le NAS (pas encore de NAS, rappels via un serveur).

## 2026-12-06 : identité « Roue »

Contexte : trois directions maquettées (Borne, Roue, Étiquette). Chez les autres applis, abonnements, entretien et garanties vivent dans des écrans séparés.
Décision : partir sur le cadran des 60 prochains jours, sombre, avec une forme par famille (rond, losange, carré) pour ne jamais compter sur la couleur seule. Tout se règle dans `lib/ui/theme.dart`, pour pouvoir changer ou mélanger plus tard.
Écarté pour l'instant : Borne (route et bornes, clair) et Étiquette (bandes d'étiqueteuse, clair).

## 2026-12-06 : rappels reprogrammés en bloc

Contexte : Android efface les notifications programmées au redémarrage, et un rappel dépend de dates qui bougent à chaque modification.
Décision : à chaque changement et à chaque ouverture, on calcule la liste des rappels à venir (`plannedReminders`, en Dart pur) et on remplace tout ce qui était programmé. Les montants sont gardés en centimes entiers.
Écarté : mettre à jour un rappel à la fois (identifiants à suivre, risque d'oublis) ; planifier par alarme répétée (ne suit pas les dates réelles).

## 2026-12-06 : un entretien en retard reste affiché

Contexte : un entretien n'a pas de date qui roule toute seule comme un abonnement.
Décision : le prochain passage est le dernier plus la périodicité, et il reste dans la liste avec un écart négatif (J+5) tant qu'on ne marque pas l'entretien fait. Le kilométrage n'est qu'une information (prochain à N km) : sans relevé automatique, il ne déclenche aucun rappel.
Écarté : faire rouler la date comme un abonnement (un entretien oublié disparaîtrait) ; un rappel au kilométrage (il faudrait que l'utilisateur saisisse le compteur en continu).

## 2026-12-07 : sauvegarde par le presse-papiers

Contexte : les données sont uniquement sur le téléphone, une sauvegarde est nécessaire ; partager un fichier ou en choisir un demande des plugins et des autorisations.
Décision : la sauvegarde est du JSON copié dans le presse-papiers, qu'on colle dans une note ; la restauration relit le presse-papiers, refuse tout texte qui n'est pas une sauvegarde Jalon et demande confirmation avant de remplacer.
Écarté : partage de fichier et sélecteur de fichier (plugins à tenir à jour pour un besoin rare) ; export réseau (contraire au principe « rien sur Internet »). Un export en fichier reste possible plus tard sans changer le format.

## 2026-12-07 : thème clair qui suit le téléphone

Contexte : la direction « Roue » est sombre, mais la lecture de jour demande un thème clair.
Décision : une seconde palette (`JalonColors.day`) aux mêmes familles en teintes plus sombres pour garder le contraste ; le thème suit le réglage du téléphone, sans réglage propre à l'appli.
Écarté : un interrupteur dans l'appli (il faudrait ranger un réglage de plus pour un gain faible) ; un thème clair unique (casse l'identité nocturne).

## 2026-12-07 : rappel au kilométrage

Contexte : la première décision écartait un rappel au kilométrage faute de relevé automatique ; un relevé saisi à la main en un geste le rend utile.
Décision : l'utilisateur relève le compteur depuis la fiche. S'il reste moins de 1 000 km avant le prochain passage (dernier kilométrage noté plus le rythme), l'entretien apparaît comme échéance du jour. Pas de notification programmée : sans date, il n'y a rien à programmer.
Écarté : estimer le kilométrage d'après le temps écoulé (faux pour qui roule peu ou beaucoup) ; une alerte permanente.

## 2026-12-07 : widget d'écran d'accueil sans plugin

Contexte : le widget doit afficher les prochaines échéances sans réseau ni dépendance de plus.
Décision : l'appli écrit `widget.json` (nom, date, type) à chaque changement ; le widget Kotlin le lit et calcule lui-même « J-3 » à chaque rafraîchissement, une alarme inexacte le relançant tous les quarts d'heure. Il reste donc juste sans rouvrir l'appli.
Écarté : le plugin `home_widget` (dépendance de plus pour un seul écran) ; écrire les « J-3 » déjà calculés (faux dès le lendemain).

## 2026-12-07 : coût et économie à prix constant sur 10 ans

Contexte : voir ce qu'un abonnement coûte, ou ce qu'une résiliation fait économiser, aide à décider.
Décision : projection simple, montant annuel multiplié par 10, sans hausse de prix ni inflation. Un abonnement résilié garde son montant, qui devient une économie. Seuls les abonnements comptent, pas les entretiens ni les garanties.
Écarté : une hausse annuelle supposée (chiffre inventé, donc discutable) ; compter les mois déjà payés avant la résiliation (aucune date de résiliation n'est conservée).

## 2026-12-07 : correctif jni et police embarquée

Contexte : `path_provider_android` 2.3.1 passe à `jni` 1.2.0 des noms de classe au mauvais format, et tout appel de chemin plante sur le téléphone ; Atelier l'a déjà rencontré. Le thème « Roue » utilisait la police du système.
Décision : `jni` et `jni_flutter` bornés sous 1.2.0 dans `dependency_overrides`, à retirer quand `path_provider_android` suivra. Barlow (licence OFL) embarquée, sans téléchargement à l'exécution.
Écarté : changer de plugin de chemins (réécriture pour un problème temporaire) ; une police chargée depuis le réseau (l'appli n'a aucune permission réseau).

## 2026-12-07 : récapitulatif à partir de trois rappels, agenda par fichier

Contexte : un jour chargé déclenchait une rafale de notifications ; l'agenda du téléphone ne s'ouvre pas depuis le presse-papiers.
Décision : trois rappels ou plus au même moment (9 h) donnent une seule notification, une ligne par échéance ; en dessous, notifications séparées. L'export `.ics` passe par la feuille de partage (`share_plus`, sans réseau ni permission), un événement sur la journée entière par échéance, sans l'échéance au kilomètre qui n'a pas de date.
Écarté : un seuil de deux (trop tôt pour justifier de regrouper) ; ajouter l'événement directement à l'agenda (permission de calendrier de plus) ; un abonnement de calendrier par adresse (demande un serveur).

## 2026-12-07 : photo de facture rangée chez l'appli, absente de la sauvegarde

Contexte : le champ `proof` existait dans le format ; il manquait le fichier et son écran.
Décision : `image_picker` ouvre l'appareil photo ou la galerie du système (aucune permission pour l'appli) ; la photo, réduite à 1 600 px, est copiée dans `proofs/` du dossier de l'appli. La sauvegarde ne garde que le nom du fichier : l'image est lourde et le presse-papiers n'est pas fait pour elle. Sur un autre téléphone, la fiche dit que la photo est absente et propose de la retirer.
Écarté : encoder la photo en base64 dans la sauvegarde (fichier énorme) ; garder le chemin du cache de l'appli photo (effacé par le système).

## 2026-12-07 : une seule appli, rangement choisi à la compilation

Contexte : l'iPhone n'a pas d'APK ; une page installable évite le compte Apple Developer.
Décision : le même code tourne sur le web, `lib/platform/app_services.dart` choisit fichiers ou stockage du navigateur à la compilation (comme Atelier). Le format JSON est le même (`item_codec.dart`). Pas de notification, de widget ni de photo sur le web : l'export `.ics` donne les rappels.
Écarté : un second dépôt pour le web (deux codes à tenir) ; un stockage IndexedDB (le texte JSON tient largement dans le stockage local).

## 2026-12-14 : lecture des relevés PDF par `syncfusion_flutter_pdf`

Contexte : les relevés de la banque arrivent en PDF ; il fallait un texte avec la mise en page pour distinguer débit et crédit par colonne.
Décision : `syncfusion_flutter_pdf` (Dart pur, hors ligne, aussi sur le web) extrait le texte avec `layoutText`, et `parseLayoutStatement` compare la colonne de chaque montant à l'en-tête « Débit / Crédit » de la page. Licence communautaire Syncfusion (gratuite pour un usage personnel).
Écarté : ML Kit sur une image de page (lent, colonnes perdues) ; `pdfrx` (moteur natif à embarquer) ; un outil Python séparé (deux codes à tenir).

## 2026-12-15 : logements loués, règles fiscales dans `rental_tax.dart`

Contexte : savoir quelle somme déclarer pour les travaux des logements loués, vides ou meublés, sans être un logiciel de comptabilité.
Décision : les règles des revenus 2025 (impots.gouv.fr, service-public.gouv.fr) vivent en constantes datées dans `lib/logic/rental_tax.dart` : lignes de la 2044, forfait de 20 € par logement, déficit imputable de 10 700 € (21 400 € pour la part de rénovation énergétique payée de 2023 à 2027), intérêts imputés d'abord sur les loyers, micro-foncier à 15 000 € et 30 %, micro-BIC à 77 700 € et 50 %. Le meublé au réel n'est pas calculé : l'amortissement se fait avec un comptable, Jalon dit seulement ce qui s'amortit. Les données vivent dans les réglages (`rental`), donc dans la sauvegarde chiffrée.
Écarté : un calcul d'impôt avec tranche marginale (Jalon ne connaît pas les autres revenus) ; l'amortissement du meublé (composants, durées : trop de cas).

## 2026-12-19 : lecture des PDF scannés par `pdfx` et ML Kit

Contexte : un PDF scanné n'a pas de texte, `syncfusion_flutter_pdf` ne rend rien et le papier importé n'est ni classé ni retrouvé par la recherche.
Décision : quand un PDF n'a pas de texte, `pdfx` (moteur PDF d'Android, hors ligne) dessine ses quatre premières pages en PNG, ML Kit les lit comme une photo, et les images sont effacées aussitôt. Un échec est noté dans le journal sans bloquer l'import. La lecture des relevés bancaires garde `syncfusion_flutter_pdf` seul : un relevé scanné perd ses colonnes, l'OCR ne les rendrait pas.
Écarté : `pdfrx` (moteur natif à embarquer, déjà écarté) ; lire toutes les pages (lent et lourd en mémoire) ; envoyer le PDF vers un service en ligne (les données restent sur le téléphone).

