# Synchronisation par le PC

« Synchroniser avec le PC » (écran Sauvegarde) met les éléments du téléphone à jour avec la
dernière version gardée sur le PC, puis y dépose le résultat. Tout ce qui voyage est chiffré par un
mot de passe de synchronisation (AES-256-GCM, clé dérivée par PBKDF2) que seuls les appareils
connaissent : le PC ne garde qu'un fichier illisible.

## Sur le PC

```
python3 tool/synchro/recevoir_synchro.py --dossier D:\synchro --jeton <le jeton du pont PC>
```

Le récepteur écoute le port 8766, refuse toute machine hors du réseau privé, exige le jeton et
limite le fichier à 25 Mo. Il range `jalon.json` dans le dossier choisi.

## Dans l'appli

Le PC se règle comme pour « Tout envoyer au PC » (adresse et jeton). Au bouton, Jalon demande le
mot de passe de synchronisation : le même sur tous les appareils.

## Fusion

Élément par élément, la version enregistrée en dernier gagne ; ce qui n'existe que d'un côté est
gardé. Une suppression ne se propage pas encore : un élément retiré d'un côté revient depuis
l'autre. Les papiers et les réglages ne sont pas encore synchronisés.
