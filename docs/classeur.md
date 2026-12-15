# Classeur : le NAS simulé sur le PC

En attendant le NAS, les papiers vivent sur le PC dans `D:\NAS`. On dépose n'importe quel
document dans `D:\NAS\entree` ; le classeur le lit, le range et le renomme, repère ce qui manque, et
prépare un fichier que Jalon relit. Le même outil passera tel quel sur le NAS.

## Installation (une fois)

1. Installer Python 3.11 ou plus (python.org, cocher « Add to PATH »).
2. Facultatif, pour lire les photos : installer Tesseract avec le français.
3. Dans PowerShell, depuis `tool\classeur` :

```
powershell -ExecutionPolicy Bypass -File installer.ps1
```

Le script installe `pypdf`, crée `D:\NAS\entree` et `D:\NAS\classeur.toml` (à compléter), puis
programme le classeur à chaque ouverture de session, sans fenêtre, avec un passage toutes les
60 secondes. `installer.ps1 -Retirer` l'arrête.

## Ce que fait un passage

| Dossier | Contenu |
|---|---|
| `entree/` | ce qu'on dépose (PDF, photos, texte) |
| `papiers/<personne>/<année>/<type>/` | les papiers reconnus, renommés `2026-03_fiche-de-paie.pdf`, `2026-04_energie_edf.pdf` |
| `a-verifier/` | ce qui n'est pas sûr, avec `…pourquoi.txt` (type, date ou personne non reconnus) |
| `doublons/` | un document au contenu déjà rangé |
| `echange/jalon-papiers.json` | documents rangés et papiers manquants, pour Jalon |
| `echange/manquants.txt` | la même liste des manquants, lisible |
| `journal/` | une ligne par document traité |

Rien n'est effacé : un document est déplacé, jamais supprimé. `--essai` montre ce qui serait fait
sans rien déplacer.

## Reconnaissance

- Type : mots-clés par type de papier (bulletin de salaire, quittance, facture d'énergie,
  téléphone et internet, relevé de compte, avis d'impôt, attestation d'assurance, chèque énergie,
  identité, autre). Les noms sont ceux de Jalon.
- Période : la période annoncée (« Période du 01/03/2026 au… »), sinon un mois écrit en lettres,
  sinon la date la plus fréquente ; l'année seule pour un papier annuel.
- Émetteur : EDF, Free, CAF… et ceux ajoutés dans `classeur.toml`.
- Montant : la ligne du total (net à payer, total TTC…).
- Personne : les mots de chaque personne dans `classeur.toml` ; aucune ou deux personnes trouvées,
  le document va dans « à vérifier ».
- Manquants : pour chaque personne, les papiers `attendus` depuis `depuis`, mois par mois (ou année
  par année) jusqu'au mois dernier.

## Dans Jalon

Papiers, bouton « Importer le point du Classeur » : choisir `echange/jalon-papiers.json` (copié du
PC sur le téléphone, par câble ou par le partage de fichiers). Jalon montre ce qu'il va faire avant
de rien changer :

- chaque document rangé devient un papier en main (type et période), sans photo ; un papier déjà
  noté n'est pas doublé ;
- une personne du Classeur se retrouve par le nom de son dossier dans Jalon, sans tenir compte des
  accents ni des majuscules (« remi » dans `classeur.toml` retrouve le dossier « Rémi ») ; une
  personne sans dossier est signalée et ses documents laissés de côté ;
- les papiers manquants selon le Classeur sont listés pour les dossiers retrouvés.

Un fichier d'une autre version ou d'un autre outil est refusé.

Tout reste sur le PC : aucun envoi, aucun service en ligne.
