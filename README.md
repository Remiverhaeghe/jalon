# Jalon

<img src="assets/icon/icon.png" alt="Logo de Jalon : une roue en trois arcs or, turquoise et bleu, avec un repère blanc" width="96">

[![CI](https://github.com/Remiverhaeghe/jalon/actions/workflows/ci.yml/badge.svg)](https://github.com/Remiverhaeghe/jalon/actions/workflows/ci.yml)

Application Android qui tient les échéances de la vie courante : abonnements et contrats, entretien qui revient (maison, voiture), garanties. Tout reste sur le téléphone : pas de compte, pas de serveur. Le seul accès réseau sert à « Tout envoyer au PC », à « Récupérer du PC » (relevés posés sur l'ordinateur) et à l'envoi hebdomadaire de la sauvegarde chiffrée, vers un ordinateur de la maison ([docs/pont-pc.md](docs/pont-pc.md)).

Un même écran « à venir » réunit les trois familles, trié par temps restant. Les 60 prochains jours se lisent sur un cadran : le haut est aujourd'hui, chaque échéance se pose sur l'anneau à sa date.

## État

Lots 1 à 3 : abonnements, entretien et garanties. Le bouton « Ajouter » demande ce qu'on suit. Un abonnement a son montant, son rythme, son renouvellement et son préavis ; un entretien a son rythme en mois (et en kilomètres), son historique de passages avec coût et kilométrage, et se marque fait ; une garantie a sa date d'achat et sa durée, sa fin se calcule. Tout apparaît sur le cadran et dans la liste, avec des notifications locales avant chaque échéance. Les données tiennent dans un fichier JSON du dossier de l'appli. Une sauvegarde se copie dans le presse-papiers et se restaure de la même façon. Les jours de rappel se règlent par élément, un abonnement peut être suspendu. Un calendrier mensuel, une recherche, des modèles de création et un thème clair complètent l'accueil. Le compteur d'un entretien se relève depuis sa fiche et l'export CSV passe par le presse-papiers. Un widget d'écran d'accueil montre les cinq prochaines échéances. Chaque abonnement chiffre son coût par mois, par an et sur 10 ans, et ce qu'une résiliation fait économiser. Les papiers (lot 6) se tiennent par dossier : ce qui manque mois par mois, les choses à faire, la photo de chaque papier, et les pièces d'identité avec leur fin de validité, rappelées trois mois avant avec la liste de ce qu'il faut réunir. Un code de 4 à 8 chiffres, ou l'empreinte du téléphone, verrouille l'appli (lot 7) ; la sauvegarde peut être chiffrée par mot de passe, et les photos et PDF joints sont chiffrés sur le téléphone, et une facture photographiée se lit sur le téléphone (ML Kit) pour remplir date, montant et fournisseur, y compris à la création d'un élément. Un papier de plusieurs pages se scanne, recadré par le téléphone, en un seul PDF chiffré dont le texte se cherche. Une recherche couvre éléments, dossiers, papiers et à-faire, un contrôle de paie compare les bulletins saisis d'un mois à l'autre, et un fichier d'échange passe l'entretien et les garanties à Home et Atelier ([docs/echange-jalon.md](docs/echange-jalon.md)). Pour gérer les papiers d'un proche : des pistes d'après les relevés, l'aide à la déclaration trimestrielle de ressources de la Caf avec un rappel tous les trois mois, et des lettres et mails de résiliation prêts à copier. Les logements loués ont leurs loyers mois par mois, leurs dépenses avec facture jointe, la fiche de la déclaration 2044 et un export pour le comptable, en CSV ou en dossier PDF chiffré avec les factures. L'écran « Impôts » de « Ma maison » réunit l'aide à la déclaration, les reçus fiscaux (export CSV), le budget de l'année, ce qui manque avant de déclarer et le dossier du comptable en PDF chiffré. Les relevés se rangent par banque et par compte (mois manquants, doublons possibles) et se rapprochent des loyers reçus ; les dépenses de logement qu'ils contiennent (taxe foncière, assurance, syndic, agence) se notent d'un geste. Le calendrier du bailleur réunit révision, assurance, fin de bail et dépôt, le déficit foncier reportable se cumule sur dix ans, et une carte d'accueil donne loyers, mois sans bail et rendement. Un papier remplacé reste parmi les anciennes versions, un dossier de location montre les pièces déjà rangées, et deux papiers de même période sont signalés. L'accueil montre la semaine à venir, se range et se masque (« Organiser l'accueil »), une pause « vacances » coupe les rappels et chaque échéance peut avoir son heure. La confirmation d'une restauration montre l'avant et l'après. La suite : [ROADMAP.md](ROADMAP.md).

## Aperçu

Données fictives, générées par la CI à chaque fusion sur `main`.

| | | |
|---|---|---|
| ![Accueil](docs/captures/01-accueil.png) | ![Accueil clair](docs/captures/02-accueil-clair.png) | ![Abonnement](docs/captures/03-abonnement.png) |
| ![Entretien](docs/captures/04-entretien.png) | ![Économie](docs/captures/05-economie.png) | ![Calendrier](docs/captures/06-calendrier.png) |
| ![Relevés](docs/captures/07-releves.png) | ![Contacts](docs/captures/08-contacts.png) | ![Récupérer du PC](docs/captures/09-recuperer-pc.png) |
| ![Analyses](docs/captures/10-analyses-roue.png) | ![Sauvegarde](docs/captures/11-sauvegarde-pc.png) | ![Patrimoine](docs/captures/12-patrimoine.png) |
| ![Retraite](docs/captures/13-retraite.png) | ![Impôt](docs/captures/14-impot.png) | ![Cap du mois](docs/captures/15-cap-du-mois.png) |

Import d'un papier : l'appli lit le texte sur le téléphone et propose la sorte, le mois et le dossier ; pour un avis d'impôt, elle reprend aussi l'année des revenus, le revenu, l'impôt et le revenu fiscal de référence dans le suivi des avis, sans rien saisir. Un bulletin de salaire est repris dans le contrôle des bulletins (salaire de base, taux, primes, congés), une pièce d'identité donne sa fin de validité, et une facture ou une attestation met à jour l'abonnement du même fournisseur ; une ligne annonce ce qui sera repris et « Annuler » le défait. Le contrôle des bulletins indique si le salaire est retrouvé dans les relevés rangés. Réglages, « Tout effacer » vide les saisies de ce téléphone (après confirmation écrite) pour repartir à zéro après des essais.

Les papiers se rangent dans une grille par sujet, sorte et année, et un mail `.eml` s'importe comme un papier. Sur le PC, un dossier de dépôt (`a-envoyer`) se récupère depuis l'accueil ; chaque fichier rangé passe dans un dossier d'historique, et les papiers repartent chiffrés vers des sous-dossiers par sujet, sorte et année. Pour une convention Syntec, la fiche du poste compare le salaire au minimum de la grille et ouvre « Mes droits » : primes, congés, famille, santé, préavis et indemnités, convention et Code du travail côte à côte, avec un lien vers chaque texte officiel. « Espace utilisé » dit la place que prennent les papiers sur le téléphone, avec un voyant et une alerte à l'accueil au-delà de 1 Go. Un mode démonstration ouvre un foyer fictif en mémoire, sans toucher aux vraies données.

## Relevés de compte

L'écran « Relevés » lit un export CSV ou un PDF de la banque, sur le téléphone, sans rien envoyer : dépenses par famille avec des budgets mensuels, reste à vivre, familles qui montent, paiements qui reviennent (à ajouter aux abonnements), prix qui change, abonnements saisis mais plus prélevés, prêts, doublons possibles, contrôle des soldes d'un PDF. Plusieurs relevés se réunissent sans doublons. Jusqu'à six familles à soi (nom et mots du libellé) s'ajoutent aux familles connues. Seuls les choix de famille, les familles à soi et les budgets sont gardés, dans les réglages. Les virements entre ses propres comptes (même montant, sens contraire, quatre jours au plus) sortent des revenus et des dépenses, et l'épargne nette se lit à part ; un reste à dépenser par jour, des barres mois par mois et une liste « À classer » complètent l'analyse. Le salaire et les entrées régulières sont repérés avec leur jour habituel : la paie attendue compte dans le reste du mois et dans le découvert prévu. L'accueil signale à regarder un montant hors de l'ordinaire, un prélèvement en double, un prix qui monte et un découvert proche. Les objectifs d'épargne peuvent se remplir avec l'épargne détectée, avec un feu par mois et la projection à douze mois. Trois PDF se partagent depuis les relevés : bilan de l'année, pistes pour l'impôt et dossier de prêt (moyennes sans libellés). Les avances entre proches se notent, avec le partage d'une dépense à deux.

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
| [docs/echange-jalon.md](docs/echange-jalon.md) | Format d'échange de l'entretien et des garanties avec Home et Atelier |
| [docs/releves-pc.md](docs/releves-pc.md) | Analyser un relevé sur le PC et l'envoyer chiffré sur le téléphone |
| [docs/web.md](docs/web.md) | Version web pour l'iPhone : installation, limites |
| [docs/publication-play-store.md](docs/publication-play-store.md) | Liste à cocher avant un envoi sur le Play Store, fiche, formulaire de sécurité des données |
| [docs/confidentialite.md](docs/confidentialite.md) | Politique de confidentialité à publier en ligne |
| [docs/decisions.md](docs/decisions.md) | Les choix qui ne se devinent pas dans le code |
| [docs/pont-pc.md](docs/pont-pc.md) | Envoi des fichiers vers le PC de la maison |
| [docs/classeur.md](docs/classeur.md) | Classeur : NAS simulé sur le PC, tri et renommage des papiers |

## Licence

Publié sous licence [PolyForm Strict 1.0.0](LICENSE) : le code peut être consulté et utilisé tel quel à des fins non commerciales, mais ni modifié, ni redistribué.
- Où placer mon argent : réserve de deux mois, placements classés par taux avec plafonds et gain par an (Livret A, LDDS, LEP, PEL, assurance vie), taux réglables à la main ; à venir : taux relevés automatiquement, courbe par placement.
