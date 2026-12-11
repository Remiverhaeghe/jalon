# Signature de l'APK

Chaque APK publiée est signée avec la même clé personnelle, pour qu'une nouvelle version remplace
la précédente sur le téléphone sans désinstallation.

## Où est la clé

- Fichier `upload-keystore.jks` (format PKCS12, alias `upload`), gardé hors des dépôts et
  sauvegardé en deux endroits hors du PC, avec ses mots de passe.
- Dans le dépôt GitHub, quatre secrets : `ANDROID_KEYSTORE_BASE64` (le fichier en base64),
  `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_PASSWORD` (le même, pour un PKCS12) et
  `ANDROID_KEY_ALIAS`. Un secret ne se relit pas : la sauvegarde du fichier est la seule copie.
- Le même fichier sert aux autres applications Flutter ; chaque dépôt a ses propres secrets.

## Ce que fait la CI

Sur `main` (fusion ou lancement manuel), l'étape « Clé de signature » reconstruit le fichier et
`android/key.properties` à partir des secrets, puis le job « Préversion pour Obtainium » publie
les APK dans une préversion `build-N`. Sans les secrets, l'APK est signée avec une clé de
débogage et n'est pas publiée.

## Vérifier la clé

```
keytool -list -keystore upload-keystore.jks
```

Le mot de passe est demandé, puis l'alias est affiché. L'empreinte SHA-256 du certificat permet de
vérifier que deux copies du fichier sont la même clé.

## Remplacer la clé

Une nouvelle clé oblige à désinstaller l'application installée (après une sauvegarde depuis
l'application) : Android refuse de remplacer une APK par une autre signée différemment. Sur le Play
Store, il faut demander à Google une réinitialisation de la clé d'envoi.

## Installer avec Obtainium

Ajouter `https://github.com/Remiverhaeghe/jalon`, activer les préversions et choisir l'APK
`arm64-v8a`.
