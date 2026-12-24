# Jalon

Application Android en Flutter qui tient les échéances et l'entretien : abonnements et contrats, entretien qui revient (maison, voiture), garanties. Suivre les conventions de Rémi (skills `conventions-remi` et `flutter-mobile-remi`). Toujours répondre en français.

- Cahier des charges : `D:\Projet_dev\_idees\jalon-cahier-des-charges.md` (lots 0 à 5).
- Règles dans `lib/logic/`, en Dart pur, sans Flutter, testées unitairement et couvertes à 95 % au moins (contrôlé par la CI).
- Aucun texte affiché en dur dans un widget : tout passe par `lib/l10n/app_fr.arb` et `app_en.arb`, les nouvelles clés rangées à côté de leurs voisines.
- Données sur le téléphone uniquement. Seule exception réseau : « Tout envoyer au PC », « Récupérer du PC » (lecture du dossier `a-envoyer`, même pont, tout par `lib/net/pc_link.dart`) et l'envoi hebdomadaire à l'ouverture (sauvegarde chiffrée pour une clé de récupération, `lib/state/weekly_send_runner.dart`), en HTTP vers un ordinateur du réseau privé de la maison (`isPrivateAddress`), tout par `lib/net/pc_link.dart` remplacée par une fausse dans les tests ; la sauvegarde part chiffrée, le jeton reste dans `pont-pc.json`, hors sauvegarde (voir `docs/pont-pc.md`). Donnée fictive seulement dans les tests et les captures.
- Palette et formes dans `lib/ui/theme.dart` : direction « Roue », sombre ; une famille se lit à la couleur, à la forme et au mot.
- Android : seuls `android/app/build.gradle.kts`, `proguard-rules.pro`, le manifeste et les fichiers du widget d'écran d'accueil (`JalonApplication.kt`, `JalonWidget.kt`, `ShareActivity.kt`, `res/layout/jalon_widget.xml`, `res/xml/jalon_widget_info.xml`) et ceux de l'écran de lancement (`res/drawable/launch_background.xml`, `res/drawable-v21/launch_background.xml`, `res/values-v31/styles.xml`) sont versionnés ; `flutter create --platforms=android --org fr.remiverhaeghe --project-name jalon .` recrée le reste. Un nouveau fichier natif s'ajoute aussi aux exceptions de `.gitignore`.
- Version web : `web/` (page d'entrée, manifeste, icônes) est versionné ; `tool/service_worker.py` écrit le cache hors ligne après `flutter build web`. Le stockage passe par `lib/platform/app_services.dart`, qui choisit fichiers (téléphone) ou stockage du navigateur (web), sans notification, widget ni photo.
- Avant de valider : `flutter gen-l10n`, `dart format lib test`, `flutter analyze`, `flutter test`.
- `README.md`, `ROADMAP.md` et `CHANGELOG.md` à jour après chaque lot ; fichiers de moins de 1000 lignes.
