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

Jalon lit ce format dès maintenant. Home et Atelier peuvent l'écrire (par exemple l'entretien des climatisations de Home) et lire celui de Jalon quand elles voudront montrer l'entretien de la maison ; aucun changement n'est nécessaire chez elles pour que Jalon fonctionne.
