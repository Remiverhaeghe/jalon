/// Version de l'appli, écrite en tête de chaque journal exporté pour savoir de quel APK il vient.
library;

/// Version de `pubspec.yaml`.
const appVersion = '0.1.0';

/// Numéro de construction de l'APK (celui de la CI) ; « dev » hors CI.
const appBuild = String.fromEnvironment('APP_BUILD', defaultValue: 'dev');

/// Début du commit construit ; « local » hors CI.
const appCommit = String.fromEnvironment('APP_COMMIT', defaultValue: 'local');

/// Version complète : `0.1.0 (build 123, commit abc1234)`.
const appVersionFull = '$appVersion (build $appBuild, commit $appCommit)';

/// Texte d'un journal exporté, précédé de la version de l'APK.
String withVersionHeader(String pText) => 'Jalon $appVersionFull\n$pText';
