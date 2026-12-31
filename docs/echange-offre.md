# Échange d'une offre d'emploi avec Jalon

Un outil du PC, comme Tremplin, peut poser une offre d'emploi dans le dossier `a-envoyer` de Jalon
(voir `pont-pc.md`). Dans « Et si j'allais ailleurs… », le bouton **Tremplin** récupère ce fichier,
remplit le formulaire (avec « Annuler ») et passe le fichier lu dans `historique`. Un fichier de la
boîte qui n'est pas une offre reste en place.

## Format

Un fichier JSON en UTF-8, de nom `offre-<quelque chose>.json` :

```json
{
  "format": "jalon-offre",
  "version": 1,
  "name": "Société Exemple",
  "annualGross": 46000,
  "months": 13,
  "percent": 80,
  "benefitsMonthly": 120,
  "leaveDays": 28,
  "skills": ["Python", "Docker"]
}
```

| Champ | Sens | Valeurs reprises |
|---|---|---|
| `format` | doit valoir `jalon-offre` | obligatoire |
| `name` | nom de l'offre | 80 caractères au plus |
| `annualGross` | brut annuel, en euros | de 10 000 à 500 000 |
| `months` | mois de salaire | 13 seulement (12 par défaut) |
| `percent` | taux d'activité | de 10 à 99 (100 par défaut) |
| `benefitsMonthly` | avantages par mois, en euros | de 0,01 à 5 000 |
| `leaveDays` | jours de congés par an | de 20 à 60 |
| `skills` | compétences demandées | 20 au plus, 30 caractères chacune |

Tous les champs sauf `format` sont facultatifs : une valeur absente ou hors plage est ignorée, un
fichier qui ne dit rien d'utile n'est pas une offre. Rien de ce fichier n'est écrit au journal.

Les compétences d'une proposition d'embauche lue en PDF ou en photo se repèrent aussi, d'après une
liste de technologies connues (`knownSkills` dans `lib/logic/offer_reader.dart`).
