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
- `jalon-compteurs-…json` : les relevés des compteurs, s'il y en a (Home en tire la consommation d'électricité réelle) ;
- `jalon-plantages-…txt` : le journal des plantages, s'il n'est pas vide.
- `jalon-journal-…txt` : le journal complet de l'appli (version de l'APK en tête ; ni nom, ni montant, ni adresse), puis le même journal découpé pour ne rien manquer :
  - `jalon-journal-erreurs-…txt` : seulement les avertissements et les erreurs (le fichier dit « aucun » quand il n'y en a pas) ;
  - `jalon-journal-detail-…txt` : les lignes très fines du journal détaillé, quand il est activé ;
  - `jalon-journal-reglages-…txt`, `jalon-journal-reseau-…txt` (pont PC, synchronisation, partage, envoi hebdomadaire), `jalon-journal-donnees-…txt` (éléments, imports, relevés, sauvegardes, photos), `jalon-journal-ecrans-…txt` : un fichier par famille de sujets, s'il a des lignes ;
- `jalon-etat-…txt` : l'état des données en nombres seulement ;
- `jalon-rapport-…txt` : le rapport de problème (version, état des données en nombres, derniers avertissements et erreurs, plantages, dernières lignes du journal), quand le journal n'est pas vide ;

Le dépôt s'arrête au premier refus et le message dit pourquoi.

## Envoi automatique chaque semaine

Sauvegarde → « Envoi automatique chaque semaine » (réglé seulement quand le PC l'est). À
l'activation, Jalon crée une **clé de récupération** et l'affiche une seule fois : à noter en
lieu sûr. Le téléphone ne garde que la **clé publique** (`envoi-semaine.json`, hors sauvegarde) ;
il peut donc chiffrer la sauvegarde sans pouvoir la relire (échange de clés X25519 éphémère,
HKDF-SHA256, AES-256-GCM, comme l'archive de Home).

À l'ouverture de l'appli, si le dernier envoi date d'au moins sept jours (ou n'a jamais eu lieu),
Jalon dépose :

- `jalon-sauvegarde-hebdo-…json` : la sauvegarde complète chiffrée pour la clé de récupération ;
- `jalon-echeances-…json` : le fichier d'échange des échéances ;
- `jalon-compteurs-…json` : les relevés des compteurs, s'il y en a.

Hors du Wi-Fi de la maison ou PC éteint, l'envoi échoue sans bruit et se retente à l'ouverture
suivante ; la date du dernier envoi ne change qu'après un dépôt réussi. Pour restaurer :
Sauvegarde → Restaurer (presse-papiers ou fichier), puis saisir la clé de récupération. Sur le PC, `python3 tool/sauvegarde/dechiffrer_sauvegarde.py fichier.json` déchiffre le fichier
avec la clé (saisie sans écho) et écrit la sauvegarde en clair, lisible par le seul propriétaire.
Éteindre
le réglage oublie la clé publique ; la réactiver crée une nouvelle clé.

## Ce qui est protégé

- Jalon n'envoie qu'à une adresse du réseau privé (`isPrivateAddress`), jamais à Internet, et
  quand on appuie sur le bouton, ou une fois par semaine à l'ouverture si l'envoi automatique est
  activé.
- Le récepteur refuse toute machine hors du réseau privé, exige le jeton, limite chaque fichier à
  25 Mo et nettoie le nom du fichier.
- Le jeton ne s'écrit dans aucun journal. La sauvegarde, qui contient les papiers et le coffre,
  part chiffrée ; le fichier des échéances et le journal des plantages partent en clair sur le
  Wi-Fi de la maison.
- Aucune redirection n'est suivie : une réponse qui renverrait vers une autre adresse ne reçoit pas le jeton. Les messages d'erreur du pont ne citent jamais l'adresse du PC dans le journal.
- La version web n'a ni ce bouton ni l'envoi automatique.

## Récupérer du PC

Dans l'autre sens, Relevés → « Récupérer du PC » (visible quand le PC est réglé) liste les fichiers
posés dans `<dossier>\jalon\a-envoyer` sur l'ordinateur (récepteur à jour : `GET /boite` et
`GET /boite/fichier`). On coche ceux que l'on veut ; ils sont lus comme des relevés choisis sur le
téléphone. Même réseau privé, même jeton, 25 Mo par fichier ; rien n'est supprimé sur le PC et rien
d'autre que le jeton ne part du téléphone.

**Un dossier où tout déposer.** Papiers → Importer → « Récupérer du PC » prend tout ce qui est dans
`<dossier>\jalon\a-envoyer` (PDF, photos, courriels `.eml`), le lit et le range d'un coup, puis dit
pour chaque fichier ce qui a été compris. Quand un papier est rangé, le téléphone le dit au PC
(`POST /boite/traite`, même jeton) : le fichier passe dans `<dossier>\jalon\historique\AAAA-MM-JJ\`
sans jamais écraser un fichier du même nom. Ce qui n'a pas été rangé (écarté, annulé, type inconnu)
reste dans `a-envoyer`. Si le PC refuse ou ne répond pas, le papier reste rangé dans l'appli et le
fichier reste dans `a-envoyer` : la récupération suivante le proposera de nouveau.

Même chose pour une sauvegarde : Sauvegarde → « Restaurer depuis le PC » prend le premier fichier coché
et le restaure comme un fichier choisi sur le téléphone (la sauvegarde chiffrée demande toujours son
mot de passe ou sa clé de récupération). Les papiers ne repartent jamais vers le PC en clair : l'import
ne fait que lire le dossier `a-envoyer`.

Pour les papiers, les PDF et les photos (JPEG, PNG) sont gardés : le type se reconnaît aux premiers
octets du fichier, pas à son nom ; tout autre fichier est écarté.

## Après un import de papiers

Quand l'envoi hebdomadaire est activé et le PC réglé, la sauvegarde chiffrée pour la clé de
récupération part aussitôt après un import réussi (fichier `jalon-sauvegarde-hebdo-…json`, avec les
papiers rangés), au lieu d'attendre la semaine. Le chiffrement est le même ; un échec se retente à
l'ouverture suivante, et la date du dernier envoi ne change qu'après un dépôt réussi.

## Envoyer un papier seul

Sur chaque papier, « Envoyer au PC (chiffré) » dépose son fichier (PDF ou photo) chiffré pour la clé
de récupération de l'envoi hebdomadaire, dans `jalon-papier-…json` : le nom ne dit rien du papier, et
rien ne part sans cette clé (le bouton n'existe que si l'envoi hebdomadaire et le PC sont réglés).
Sur le PC, `python3 tool/sauvegarde/dechiffrer_sauvegarde.py jalon-papier-….json` demande la clé et
réécrit le fichier d'origine, lisible par vous seul, dans des sous-dossiers qui reprennent ceux de
l'appli : sujet, sorte, puis année pour ce qui revient chaque mois.

```
Jalon\
  Travail\Bulletin de paie\2026\Bulletin de paie 2026-04.pdf
  Maison et factures\Quittance de loyer\2026\Quittance de loyer 2026-04.pdf
  Impôts\Avis d'impôt\Avis d'impôt 2026.pdf
```

Plusieurs fichiers se déchiffrent d'un coup (`jalon-papier-*.json`, la clé n'est demandée qu'une
fois) et `--sortie D:\Jalon` choisit le dossier de rangement. Un papier déjà rangé n'est jamais
écrasé : le suivant prend « (2) ». Aucun morceau du chemin ne peut sortir du dossier de rangement.

## Tout un dossier, et la dernière récupération

« Envoyer le dossier au PC (chiffré) » (en haut d'un dossier de papiers) envoie un fichier
`jalon-papier-N-…json` par papier qui a un fichier, chiffré comme un papier seul. À côté du bouton
« Voir ce qui attend sur le PC » (Relevés), un rond dit l'âge de la dernière récupération réussie :
vert jusqu'à une semaine, orange jusqu'à trois, rouge au-delà ; la date est gardée dans
`pont-pc.json`, avec le jeton, hors sauvegarde.
