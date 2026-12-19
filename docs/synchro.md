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
gardé. Une suppression se propage : elle est notée (identifiant et jour, six mois) et retire l'élément des
autres appareils, sauf s'il y a été enregistré après. Les papiers et les réglages saisis
sont ajoutés quand ils manquent d'un côté (même identifiant : la version locale reste, rien n'est
écrasé ni retiré, sauf ce qui ne peut que se compléter : démarche plus avancée, photo d'un papier, fin d'une règle ; un dossier ou une pièce d'identité modifié des deux côtés garde la version la plus récente, d'après sa date de modification). Les photos et pièces jointes voyagent aussi (voir plus bas).

## Version web

Une page en HTTPS (GitHub Pages) ne peut pas appeler une adresse HTTP de la maison : les
navigateurs bloquent ce mélange. Le récepteur sert donc lui-même la version web :

```
flutter build web
python3 tool/synchro/recevoir_synchro.py --dossier D:\synchro --jeton … --web build\web
```

Ouvre `http://<adresse du PC>:8766/` depuis un appareil de la maison : la page et la synchro
ont la même origine, le bouton « Synchroniser avec le PC » ne demande que le jeton. Le jeton reste
dans le navigateur, jamais dans une sauvegarde. La page servie ne contient aucune donnée ; seules
les machines du réseau privé la reçoivent. Sur le web, « Tout envoyer au PC » et l'envoi du
journal n'existent pas.

## Photos

Les pièces jointes partent dans le même fichier chiffré que les éléments (`proofs` et `paperProofs`). À la fusion, une pièce absente d'ici est rangée ; une pièce déjà présente n'est pas touchée. Le récepteur accepte 25 Mo par dépôt : au-delà, la synchronisation échoue et le dit.
