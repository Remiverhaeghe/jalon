/// Les listes de valeurs de « Corriger mon poste » : conventions connues, niveaux de la convention
/// choisie (le coefficient ou le groupe dépend de la convention). Une valeur libre reste permise :
/// une liste aide à choisir, elle n'enferme pas.
library;

import 'convention_minimum.dart';
import 'convention_rights_metal.dart';

/// La famille d'une convention, d'après son nom ou son numéro.
enum ConventionFamily { syntec, metallurgy, other }

ConventionFamily conventionFamily(String? pConvention) {
  if (isSyntec(pConvention)) {
    return ConventionFamily.syntec;
  }
  if (isMetallurgy(pConvention)) {
    return ConventionFamily.metallurgy;
  }

  return ConventionFamily.other;
}

/// Conventions collectives courantes, écrites comme sur un bulletin : nom puis numéro IDCC.
const knownConventions = <String>[
  'Syntec (1486)',
  'Métallurgie (3248)',
  'Commerce de gros (573)',
  'Hôtels, cafés, restaurants (1979)',
  'Transports routiers (16)',
  'Banque (2120)',
  'Immobilier (1527)',
  'Industries chimiques (44)',
  'Pharmacie d\'officine (1996)',
  'Animation (1518)',
  'Propreté (3043)',
  'Prévention et sécurité (1351)',
  'Boulangerie-pâtisserie artisanale (843)',
];

/// Ce que dit un niveau en plus de sa valeur.
enum LevelKind { etam, manager, group, groupManager }

/// Un niveau proposé : [value] est ce qui s'écrit dans le poste (coefficient « 170 », « Groupe C »).
class LevelChoice {
  const LevelChoice({required this.value, required this.kind, this.position});

  final String value;
  final LevelKind kind;

  /// Position de la grille (« 3.1 ») ; null hors Syntec.
  final String? position;
}

const _groups = ['A', 'B', 'C', 'D', 'E', 'F', 'G', 'H', 'I'];

/// Les niveaux de la convention [pConvention] ; vide quand elle n'a pas de liste connue.
List<LevelChoice> levelChoices(String? pConvention) => switch (conventionFamily(pConvention)) {
  ConventionFamily.syntec => [
    for (final vLevel in syntecLevels)
      LevelChoice(
        value: '${vLevel.coefficient}',
        kind: vLevel.isManager ? LevelKind.manager : LevelKind.etam,
        position: vLevel.position,
      ),
  ],
  ConventionFamily.metallurgy => [
    for (final vGroup in _groups)
      LevelChoice(
        value: 'Groupe $vGroup',
        kind: vGroup.compareTo('F') >= 0 ? LevelKind.groupManager : LevelKind.group,
      ),
  ],
  ConventionFamily.other => const [],
};

/// Vrai quand [pCoefficient] va avec [pConvention] : toujours pour une convention sans liste,
/// sinon seulement pour un niveau de la liste.
bool levelFits(String? pConvention, String? pCoefficient) {
  if (pCoefficient == null || pCoefficient.trim().isEmpty) {
    return true;
  }

  return switch (conventionFamily(pConvention)) {
    ConventionFamily.syntec => syntecLevel(pCoefficient) != null,
    ConventionFamily.metallurgy => metallurgyGroup(pCoefficient, null) != null,
    ConventionFamily.other => true,
  };
}
