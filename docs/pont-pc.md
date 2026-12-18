# Pont vers le PC

« Tout envoyer au PC » (écran Sauvegarde) dépose les fichiers de Jalon sur un ordinateur du
réseau de la maison, sans passer par la feuille de partage. Le récepteur est celui de Home
(`tool/recevoir_diagnostic.py` du dépôt Home, Python 3 sans dépendance) : chaque appli se range
dans un dossier à son nom.

## Sur le PC

```
python3 recevoir_diagnostic.py --dossier D:\diagnostics\diagnostics
```

Les fichiers de Jalon arrivent dans `D:\diagnostics\diagnostics\jalon`, à côté de ceux de Home.
Le récepteur affiche son adresse, son port (8765 par défaut) et son jeton.

## Dans l'appli

Au premier envoi, Jalon demande l'adresse, le port et le jeton affichés par le récepteur, puis les
garde dans `pont-pc.json` (privé à l'appli, jamais dans une sauvegarde). « Régler le PC » les
change.

## Ce qui part

Avec la date dans le nom, pour ne rien écraser :

- `jalon-sauvegarde-chiffree-…json` : la sauvegarde complète (éléments, papiers, réglages,
  photos), chiffrée par le mot de passe demandé à chaque envoi, la même que la sauvegarde
  chiffrée par fichier ;
- `jalon-echeances-…json` : le fichier d'échange lu par Home et Atelier ;
- `jalon-plantages-…txt` : le journal des plantages, s'il n'est pas vide.
- `jalon-journal-…txt` : le journal de l'appli (rappels programmés, imports, sauvegardes, dépôts, photos ; ni nom, ni montant, ni adresse) ;

Le dépôt s'arrête au premier refus et le message dit pourquoi.

## Ce qui est protégé

- Jalon n'envoie qu'à une adresse du réseau privé (`isPrivateAddress`), jamais à Internet, et
  seulement quand on appuie sur le bouton.
- Le récepteur refuse toute machine hors du réseau privé, exige le jeton, limite chaque fichier à
  25 Mo et nettoie le nom du fichier.
- Le jeton ne s'écrit dans aucun journal. La sauvegarde, qui contient les papiers et le coffre,
  part chiffrée ; le fichier des échéances et le journal des plantages partent en clair sur le
  Wi-Fi de la maison.
- La version web n'a pas ce bouton.
