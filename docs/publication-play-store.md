# Publier Jalon sur le Play Store

À cocher avant chaque envoi. La publication et l'inscription des testeurs se font dans la console Play, par Rémi.

## Compte et calendrier

- [ ] Compte développeur personnel : test fermé avec au moins 12 testeurs inscrits pendant 14 jours d'affilée avant de pouvoir demander l'accès à la production. À prévoir dans le calendrier : c'est le délai le plus long.
- [ ] Liste de 12 testeurs (adresses Google) prête avant d'ouvrir le test.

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
| L'appli partage-t-elle des données ? | Non | Aucun accès réseau, aucune autorisation Internet. |
| Les données sont-elles chiffrées en transit ? | Sans objet | Rien ne transite. |
| Peut-on demander la suppression ? | Oui | Désinstaller l'appli efface tout ; chaque élément et chaque photo se supprime depuis l'appli. |

À revérifier à chaque nouvelle dépendance : `share_plus`, `file_picker` et `image_picker` passent par les applis du système et ne lisent que ce que l'utilisateur choisit.

## Autorisations déclarées

| Autorisation | Usage |
|---|---|
| `POST_NOTIFICATIONS` | Rappels avant une échéance. |
| `RECEIVE_BOOT_COMPLETED` | Reprogrammer les rappels après un redémarrage du téléphone (Android les efface). |

Aucune autorisation réseau, appareil photo, stockage, localisation ou contacts : la photo d'une facture est prise par l'application photo du système, et le fichier de sauvegarde passe par la feuille de partage et le sélecteur de fichiers.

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
- Sauvegarde par fichier ou presse-papiers, export vers l'agenda et vers un tableur.

Tes données restent sur ton téléphone : Jalon n'a aucun accès à Internet, aucun compte, aucune publicité.
