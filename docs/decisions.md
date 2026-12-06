# Décisions

Une entrée datée par choix qui ne se devine pas en lisant le code. Une décision qui change ajoute une entrée, les anciennes ne sont pas réécrites.

## 2026-12-06 : un seul noyau pour trois usages

Contexte : abonnements, entretien et garanties ont tous un élément, une échéance, un rappel et un historique.
Décision : un modèle commun, avec un onglet et des champs propres par famille, plutôt que trois applis ou trois écrans séparés.
Écarté : une appli par usage (trois dépôts à tenir pour un même besoin) ; une liste de tâches générique (elle perd les montants et les périodicités).

## 2026-12-06 : téléphone seul, aucune autorisation réseau

Contexte : les données sont personnelles (contrats, factures) et il n'y a pas de NAS pour le moment.
Décision : Flutter, stockage et rappels en local, pas de permission `INTERNET`. Une synchronisation viendra plus tard, seulement si un serveur est là.
Écarté : Symfony sur le NAS (pas encore de NAS, rappels via un serveur).

## 2026-12-06 : identité « Roue »

Contexte : trois directions maquettées (Borne, Roue, Étiquette). Chez les autres applis, abonnements, entretien et garanties vivent dans des écrans séparés.
Décision : partir sur le cadran des 60 prochains jours, sombre, avec une forme par famille (rond, losange, carré) pour ne jamais compter sur la couleur seule. Tout se règle dans `lib/ui/theme.dart`, pour pouvoir changer ou mélanger plus tard.
Écarté pour l'instant : Borne (route et bornes, clair) et Étiquette (bandes d'étiqueteuse, clair).
