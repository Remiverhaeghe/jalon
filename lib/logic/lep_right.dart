/// Plafonds de revenu fiscal de référence du livret d'épargne populaire, métropole, en euros, de 1 à
/// 3 parts par quart de part (valeurs 2026, revenus 2024 : à mettre à jour chaque année).
const _lepCeilings = [23028, 26103, 29177, 32252, 35326, 38401, 41475, 44550, 47624];
const _lepQuarter = 3075;
const _lepHalf = 6149;

/// Ce que dit l'avis d'impôt du droit au LEP.
enum LepRight { yes, no, unknown }

/// Le plafond, en centimes, pour [pParts] parts : la table jusqu'à 3 parts, puis la majoration par
/// demi-part et par quart de part. Sous une part, celui d'une part.
int lepCeilingCents(double pParts) {
  final vQuarters = pParts <= 1 ? 0 : ((pParts - 1) * 4).round();
  if (vQuarters < _lepCeilings.length) {
    return _lepCeilings[vQuarters] * 100;
  }
  final vExtra = vQuarters - (_lepCeilings.length - 1);

  return (_lepCeilings.last + (vExtra ~/ 2) * _lepHalf + (vExtra % 2) * _lepQuarter) * 100;
}

/// Le droit au LEP d'après le revenu fiscal de référence ([pIncomeCents]) et les parts ; inconnu
/// tant que l'un des deux n'est pas lu sur l'avis.
LepRight lepRightOf({required int pIncomeCents, required double pParts}) {
  if (pIncomeCents <= 0 || pParts <= 0) {
    return LepRight.unknown;
  }

  return pIncomeCents <= lepCeilingCents(pParts) ? LepRight.yes : LepRight.no;
}
