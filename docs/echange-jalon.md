# Échange avec Home et Atelier

Jalon, Home et Atelier gardent chacune leurs données sur le téléphone. Pour ne pas saisir deux fois un entretien ou une garantie, elles s'échangent un fichier JSON. Rien ne passe par Internet : l'envoi se fait par la feuille de partage, la lecture ouvre un fichier choisi, depuis l'écran Sauvegarde (« Envoyer l'entretien à Home ou Atelier », « Ajouter l'entretien d'un fichier Home ou Atelier »).

## Format `jalon-echeances`, version 1

```json
{
  "format": "jalon-echeances",
  "version": 1,
  "source": "jalon",
  "exportedAt": "2026-12-06",
  "items": [
    {"id": "jalon:1733", "family": "upkeep", "name": "Chaudière", "everyMonths": 12, "last": "2026-05-10", "group": "Maison"},
    {"id": "jalon:1734", "family": "warranty", "name": "Lave-linge", "purchased": "2025-02-03", "warrantyMonths": 24}
  ]
}
```

- `source` : `jalon`, `home` ou `atelier`. Jalon refuse un fichier dont la source est `jalon` : il ne se relit pas lui-même.
- `id` : stable et non vide, préfixé par la source (`home:clim-salon`). C'est lui qui évite les doublons : un élément déjà connu n'est pas touché (historique, note et rappels de Jalon restent).
- `family` : `upkeep` (entretien, avec `everyMonths` supérieur à zéro et `last` facultatif, le dernier passage) ou `warranty` (garantie, avec `purchased` et `warrantyMonths` supérieur à zéro). Les abonnements ne sont ni écrits ni lus : ils vivent dans les relevés.
- `group` : facultatif, le groupe libre de la fiche.
- Dates au format `AAAA-MM-JJ`.
- Une ligne inutilisable est ignorée, le reste est gardé. Un élément arrêté n'est pas exporté.

## Côté Home et Atelier

Jalon lit ce format. Home l'écrit (entretien des climatisations, « Partager vers Jalon » dans ses rappels) et le lit : « Ajouter l'entretien d'un fichier Jalon » ajoute aux rappels de Home chaque entretien qui revient, depuis son dernier passage, sans toucher un rappel du même nom. Atelier peut faire de même ; aucun changement n'est nécessaire chez elles pour que Jalon fonctionne.

## Format `jalon-compteurs`, version 1

Jalon écrit, Home lit (« Lire le compteur de Jalon » dans le bilan chauffage). Les champs `format` (`jalon-compteurs`), `version` (1), `source` (`jalon`) et `exportedAt` (`AAAA-MM-JJ`) ouvrent le fichier ; `meters` liste les compteurs : `id`, `kind` (`water`, `electricity` ou `gas`), `label` facultatif et `readings`, des relevés d'index `{ "date": "AAAA-MM-JJ", "value": 1234.5 }` (m³ pour l'eau et le gaz, kWh pour l'électricité). Home n'en garde que l'électricité, le compteur le mieux relevé, et ne donne de consommation que pour un mois que les relevés couvrent en entier. Aucun montant, nom ni adresse ne part.
