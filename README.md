# Jalon

[![CI](https://github.com/Remiverhaeghe/jalon/actions/workflows/ci.yml/badge.svg)](https://github.com/Remiverhaeghe/jalon/actions/workflows/ci.yml)

Application Android qui tient les échéances de la vie courante : abonnements et contrats, entretien qui revient (maison, voiture), garanties. Tout reste sur le téléphone : pas de compte, pas de serveur, aucune autorisation réseau.

Un même écran « à venir » réunit les trois familles, trié par temps restant. Les 60 prochains jours se lisent sur un cadran : le haut est aujourd'hui, chaque échéance se pose sur l'anneau à sa date.

## État

Lot 0 : le squelette tourne (thème, textes français et anglais, cadran vide, CI, APK). Les abonnements arrivent au lot 1, voir [ROADMAP.md](ROADMAP.md).

## Stack

Flutter (Android seul pour l'instant), Dart. Règles dans `lib/logic/`, en Dart pur, testées et couvertes à 95 % au moins. Textes dans `lib/l10n/` (français et anglais).

## Lancement

```bash
flutter pub get
flutter gen-l10n                  # textes traduits, générés dans lib/l10n/gen
flutter run
dart format lib test
flutter analyze
flutter test
```

Seuls `android/app/build.gradle.kts` et le manifeste sont versionnés. Le reste du dossier Android se recrée avec :

```bash
flutter create --platforms=android --org fr.remiverhaeghe --project-name jalon .
```

## Installer sur le téléphone

Chaque fusion sur `main` publie l'APK dans une préversion `build-N`, que Obtainium sait suivre. La publication demande que les secrets de signature du dépôt soient renseignés (`ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS`) ; sans eux, l'APK est signée avec une clé de débogage et ne remplace pas la précédente.

## Documentation

| Document | Contenu |
|---|---|
| [ROADMAP.md](ROADMAP.md) | Les lots à venir, un par ligne |
| [CHANGELOG.md](CHANGELOG.md) | Ce qui a changé |
| [docs/decisions.md](docs/decisions.md) | Les choix qui ne se devinent pas dans le code |

## Licence

Publié sous licence [PolyForm Strict 1.0.0](LICENSE) : le code peut être consulté et utilisé tel quel à des fins non commerciales, mais ni modifié, ni redistribué.
