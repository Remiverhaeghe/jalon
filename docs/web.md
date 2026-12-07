# Version web de Jalon

Pour l'iPhone, sans compte Apple Developer : une page installable depuis Safari, publiée sur GitHub Pages à l'adresse `https://remiverhaeghe.github.io/jalon/` une fois Pages activé.

## Installer

1. Ouvrir l'adresse dans Safari.
2. Partager, puis « Sur l'écran d'accueil ».

L'appli s'ouvre ensuite en plein écran et fonctionne hors ligne (cache du service worker `sw.js`).

## Où sont les données

Dans le stockage local du navigateur, sur l'appareil. Rien n'est envoyé. Attention : effacer les données du site dans Safari efface aussi les éléments de Jalon ; faire une sauvegarde par fichier avant.

## Ce que le web ne fait pas

- Pas de notification programmée : pour être prévenu, envoyer les échéances vers l'agenda (écran Sauvegarde, « Envoyer vers l'agenda »), qui rappellera avant chaque date.
- Pas de widget d'écran d'accueil.
- Pas de photo de facture.

## Construire

`flutter create --platforms=web --org fr.remiverhaeghe --project-name jalon .`, puis `flutter build web --release --base-href /jalon/` et `python3 tool/service_worker.py build/web`. La CI le fait et vérifie que l'appli démarre dans Chrome.

## Mise en ligne

Activer Pages dans le dépôt (Settings, Pages, source « GitHub Actions »). Tant que ce n'est pas fait, l'étape de publication de la CI échoue sans rendre le contrôle rouge.
