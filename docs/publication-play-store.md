# Publier Jalon sur le Play Store

À cocher avant chaque envoi. La publication et l'inscription des testeurs se font dans la console Play, par Rémi.

## Compte et calendrier

- [ ] Compte développeur personnel : test fermé avec au moins 12 testeurs inscrits pendant 14 jours d'affilée avant de pouvoir demander l'accès à la production. À prévoir dans le calendrier : c'est le délai le plus long.
- [ ] Liste de 12 testeurs (adresses Google) prête avant d'ouvrir le test.

## Calendrier du test fermé

Le test dure 14 jours d'affilée avec 12 testeurs inscrits au moins. Repères à noter dans la console :

- [ ] Jour 0 : test fermé ouvert, lien d'inscription envoyé aux 12 testeurs, première version installée par chacun.
- [ ] Jour 7 : relance des testeurs qui n'ont pas encore ouvert l'appli ; correctifs éventuels dans une nouvelle version (le test continue, le compteur ne repart pas).
- [ ] Jour 14 : au moins 12 testeurs toujours inscrits ; demande d'accès à la production.
- [ ] Retours des testeurs relus (plantages : « Sauvegarde » > journal des plantages, partagé par le testeur).

## Application

- [ ] Niveau d'API cible à jour : 36 (Android 16) pour les nouvelles applis et les mises à jour depuis le 31 août 2026. `targetSdk` est déjà `max(flutter.targetSdkVersion, 36)` dans `android/app/build.gradle.kts` ; revérifier la règle en vigueur avant chaque envoi, elle monte chaque année.
- [ ] `versionCode` augmenté à chaque envoi (`version: X.Y.Z+N` dans `pubspec.yaml`) : la CI le fixe avec `--build-number`, vérifier qu'il dépasse celui du dernier envoi.
- [ ] Bundle signé : `flutter build appbundle --release` (la CI construit une APK pour Obtainium ; le Play Store demande un `.aab`).
- [ ] Signature d'application par Google Play activée ; clé d'importation gardée hors du dépôt et sauvegardée à deux endroits.
- [ ] Icône adaptative en place (`assets/icon`, générée par `flutter_launcher_icons` en CI).

## Fiche

- [ ] Icône 512 × 512 (`assets/icon/icon.png` réduit).
- [ ] Image de présentation 1024 × 500.
- [ ] Au moins deux captures, prises sur les données fictives du workflow Captures (`docs/captures`).
- [ ] Description courte (80 caractères) et longue : voir ci-dessous.
- [ ] Adresse de contact publique.

## Confidentialité et conformité

- [ ] Politique de confidentialité publiée en ligne (texte dans `docs/confidentialite.md`, à publier sur GitHub Pages ou le portfolio) et son adresse saisie dans la console.
- [ ] Formulaire « Sécurité des données » rempli d'après ce que fait le code (voir le tableau ci-dessous), dépendances comprises.
- [ ] Questionnaire de classification du contenu.
- [ ] Déclaration d'application sans publicité.
- [ ] Déclaration des autorisations : notifications et redémarrage (voir ci-dessous).

## Formulaire « Sécurité des données »

| Question | Réponse | Pourquoi |
|---|---|---|
| L'appli collecte-t-elle des données ? | Non | Tout reste sur le téléphone, dans le dossier de l'appli. |
| L'appli partage-t-elle des données ? | Non | Le seul envoi va vers un ordinateur du réseau local de l'utilisateur, à sa demande : ce n'est ni l'auteur ni un tiers. |
| Les données sont-elles chiffrées en transit ? | Oui pour la sauvegarde | La sauvegarde part chiffrée par le mot de passe de l'utilisateur ; le fichier des échéances et le journal des plantages partent en clair sur le réseau local. |
| Peut-on demander la suppression ? | Oui | Désinstaller l'appli efface tout ; chaque élément et chaque photo se supprime depuis l'appli. |

Le journal des plantages reste sur le téléphone (date, type d'erreur, quatre lignes de trace, jamais le message ni une donnée personnelle) ; il ne part que si l'utilisateur le partage lui-même depuis « Sauvegarde ».

À revérifier à chaque nouvelle dépendance : `share_plus`, `file_picker` et `image_picker` passent par les applis du système et ne lisent que ce que l'utilisateur choisit. `google_mlkit_document_scanner` ouvre le scanner de documents des services Google Play : l'appli ne demande pas l'appareil photo et ne reçoit que les pages validées.

## Autorisations déclarées

| Autorisation | Usage |
|---|---|
| `POST_NOTIFICATIONS` | Rappels avant une échéance. |
| `RECEIVE_BOOT_COMPLETED` | Reprogrammer les rappels après un redémarrage du téléphone (Android les efface). |
| `INTERNET` | « Tout envoyer au PC » : dépôt sur un ordinateur du réseau local (adresse privée seulement), à la demande de l'utilisateur. |

Aucune autorisation appareil photo, stockage, localisation ou contacts, et Internet seulement pour le réseau local : la photo d'une facture est prise par l'application photo du système, et le fichier de sauvegarde passe par la feuille de partage et le sélecteur de fichiers.

## Texte de la fiche

Titre : Jalon, échéances et entretien

Description courte : Abonnements, entretien, garanties : tout ce qui revient, avec un rappel avant.

Description longue :

Jalon garde sur ton téléphone les dates qui coûtent de l'argent quand on les oublie.

- Abonnements et contrats : montant, rythme, renouvellement et date limite du préavis. Un abonnement chiffre ce qu'il coûte par mois, par an et sur 10 ans, et ce qu'une résiliation fait économiser.
- Entretien : chaudière, voiture, filtres. Rythme en mois ou en kilomètres, historique des passages avec leur coût.
- Garanties : date d'achat, durée, fin calculée, photo de la facture.
- Un cadran des 60 prochains jours, un calendrier, un widget d'écran d'accueil.
- Des rappels avant chaque échéance, regroupés quand ils tombent le même jour.
- Papiers et démarches : dossiers de papiers attendus, démarches envoyées avec relance au bout du délai choisi (7, 15 ou 30 jours), courriers types, export du dossier en PDF.
- Comptes : relevés lus sur le téléphone, mois par mois, prélèvements qui changent, objectifs d'épargne.
- Maison et voiture : carnet d'entretien, appareils avec leur âge, coût de chaque contrat, contrats à renégocier.
- Saisie rapide d'une ligne (« Streaming 13,99 par mois le 20 ») et visite guidée de l'appli.
- Sauvegarde chiffrée par fichier ou presse-papiers, export vers l'agenda et vers un tableur.

Tes données restent sur ton téléphone : aucun compte, aucune publicité ; un envoi vers ton PC, sur ton réseau, seulement si tu le demandes.
