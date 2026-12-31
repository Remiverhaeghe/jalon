/// Le minimum de la convention collective du poste (Syntec, pour l'instant) : le niveau se lit sur
/// le coefficient du bulletin, le minimum sur la grille de la branche, relevé au SMIC quand la
/// grille passe dessous. Rien ne part sur Internet : la grille est ici, datée.
///
/// Source : accord du 26 juin 2024 relatif aux salaires minimaux de la branche Syntec (annexe III),
/// étendu par arrêté du 8 novembre 2024, applicable depuis le 1er janvier 2025 (Légifrance,
/// KALIARTI000050228718). Aucun nouvel accord de salaires n'avait été signé fin 2026 : à mettre à
/// jour dès qu'un avenant paraît.
library;

import 'payslip_job.dart';

/// Le niveau d'une grille : sa position et son coefficient.
class ConventionLevel {
  const ConventionLevel({
    required this.coefficient,
    required this.position,
    required this.minimumCents,
    required this.isManager,
  });

  final int coefficient;
  final String position;

  /// Minimum mensuel brut de la grille, à temps plein, en centimes.
  final int minimumCents;

  /// Vrai pour les ingénieurs et cadres, faux pour les ETAM.
  final bool isManager;
}

/// Date d'application de la grille ci-dessous.
final syntecScaleSince = DateTime(2025);

const _syntec = <ConventionLevel>[
  ConventionLevel(coefficient: 240, position: '1.1', minimumCents: 181500, isManager: false),
  ConventionLevel(coefficient: 250, position: '1.2', minimumCents: 184500, isManager: false),
  ConventionLevel(coefficient: 275, position: '2.1', minimumCents: 187500, isManager: false),
  ConventionLevel(coefficient: 310, position: '2.2', minimumCents: 190500, isManager: false),
  ConventionLevel(coefficient: 355, position: '2.3', minimumCents: 204500, isManager: false),
  ConventionLevel(coefficient: 400, position: '3.1', minimumCents: 218500, isManager: false),
  ConventionLevel(coefficient: 450, position: '3.2', minimumCents: 234000, isManager: false),
  ConventionLevel(coefficient: 500, position: '3.3', minimumCents: 249000, isManager: false),
  ConventionLevel(coefficient: 95, position: '1.1', minimumCents: 213500, isManager: true),
  ConventionLevel(coefficient: 100, position: '1.2', minimumCents: 224000, isManager: true),
  ConventionLevel(coefficient: 105, position: '2.1', minimumCents: 231500, isManager: true),
  ConventionLevel(coefficient: 115, position: '2.1', minimumCents: 253000, isManager: true),
  ConventionLevel(coefficient: 130, position: '2.2', minimumCents: 285000, isManager: true),
  ConventionLevel(coefficient: 150, position: '2.3', minimumCents: 327500, isManager: true),
  ConventionLevel(coefficient: 170, position: '3.1', minimumCents: 365000, isManager: true),
  ConventionLevel(coefficient: 210, position: '3.2', minimumCents: 449500, isManager: true),
  ConventionLevel(coefficient: 270, position: '3.3', minimumCents: 575500, isManager: true),
];

/// La grille d'avant, en vigueur du 1er janvier 2023 au 31 décembre 2024 (avenants 47, 1 et 2 à
/// l'avenant 47), montants arrondis à l'euro comme publiés. Avant 2023, la grille n'est pas connue.
final syntecOldScaleSince = DateTime(2023);

/// Les niveaux de la grille Syntec en vigueur : ETAM d'abord, puis ingénieurs et cadres.
List<ConventionLevel> get syntecLevels => _syntec;

const _syntecOld = <ConventionLevel>[
  ConventionLevel(coefficient: 240, position: '1.1', minimumCents: 171500, isManager: false),
  ConventionLevel(coefficient: 250, position: '1.2', minimumCents: 174500, isManager: false),
  ConventionLevel(coefficient: 275, position: '2.1', minimumCents: 177500, isManager: false),
  ConventionLevel(coefficient: 310, position: '2.2', minimumCents: 183100, isManager: false),
  ConventionLevel(coefficient: 355, position: '2.3', minimumCents: 197100, isManager: false),
  ConventionLevel(coefficient: 400, position: '3.1', minimumCents: 211100, isManager: false),
  ConventionLevel(coefficient: 450, position: '3.2', minimumCents: 226600, isManager: false),
  ConventionLevel(coefficient: 500, position: '3.3', minimumCents: 241500, isManager: false),
  ConventionLevel(coefficient: 95, position: '1.1', minimumCents: 203300, isManager: true),
  ConventionLevel(coefficient: 100, position: '1.2', minimumCents: 214000, isManager: true),
  ConventionLevel(coefficient: 105, position: '2.1', minimumCents: 224100, isManager: true),
  ConventionLevel(coefficient: 115, position: '2.1', minimumCents: 245400, isManager: true),
  ConventionLevel(coefficient: 130, position: '2.2', minimumCents: 277400, isManager: true),
  ConventionLevel(coefficient: 150, position: '2.3', minimumCents: 320100, isManager: true),
  ConventionLevel(coefficient: 170, position: '3.1', minimumCents: 357700, isManager: true),
  ConventionLevel(coefficient: 210, position: '3.2', minimumCents: 441900, isManager: true),
  ConventionLevel(coefficient: 270, position: '3.3', minimumCents: 568100, isManager: true),
];

/// Le niveau de [pCoefficient] dans la grille en vigueur au jour [pDate] : celle de 2025 depuis le
/// 1er janvier 2025, celle de 2023 et 2024 avant ; null avant 2023 ou hors grille.
ConventionLevel? syntecLevelAt(String? pCoefficient, DateTime pDate) {
  if (!pDate.isBefore(syntecScaleSince)) {
    return syntecLevel(pCoefficient);
  }
  if (pDate.isBefore(syntecOldScaleSince)) {
    return null;
  }
  final vCurrent = syntecLevel(pCoefficient);
  if (vCurrent == null) {
    return null;
  }
  for (final vLevel in _syntecOld) {
    if (vLevel.coefficient == vCurrent.coefficient) {
      return vLevel;
    }
  }

  return null;
}

/// Le SMIC mensuel brut (151,67 h) à partir de chaque date : en dessous, la grille ne s'applique
/// plus. Avant la première date, aucun plancher n'est appliqué.
final _smic = <(DateTime, int)>[(DateTime(2026, 6), 186702), (DateTime(2026, 12), 189735)];

/// Vrai quand [pConvention] (telle qu'écrite sur le bulletin) est la convention Syntec : son nom
/// courant, « bureaux d'études techniques », « Syntec-Cinov » ou son numéro 1486.
bool isSyntec(String? pConvention) {
  if (pConvention == null) {
    return false;
  }
  final vText = pConvention.toLowerCase().replaceAll('’', '\'');

  return vText.contains('syntec') ||
      vText.contains('cinov') ||
      vText.contains('bureaux d\'études techniques') ||
      vText.contains('bureaux d\'etudes techniques') ||
      RegExp(r'\b1486\b').hasMatch(vText);
}

/// Le niveau de grille d'un coefficient lu sur le bulletin (« 170 », « coeff. 170 »…) ; null quand
/// le coefficient n'est pas un niveau de la grille.
ConventionLevel? syntecLevel(String? pCoefficient) {
  final vDigits = pCoefficient == null ? null : RegExp(r'\d{2,3}').firstMatch(pCoefficient);
  if (vDigits == null) {
    return null;
  }
  final vValue = int.parse(vDigits.group(0)!);
  for (final vLevel in _syntec) {
    if (vLevel.coefficient == vValue) {
      return vLevel;
    }
  }

  return null;
}

/// Le niveau de grille juste au-dessus de [pCoefficient] dans la même famille (ETAM ou cadres),
/// celui dont le minimum est le plus proche au-dessus ; null au sommet ou hors grille.
ConventionLevel? nextSyntecLevel(String? pCoefficient) {
  final vNow = syntecLevel(pCoefficient);
  if (vNow == null) {
    return null;
  }
  ConventionLevel? rNext;
  for (final vLevel in _syntec) {
    if (vLevel.isManager == vNow.isManager &&
        vLevel.minimumCents > vNow.minimumCents &&
        (rNext == null || vLevel.minimumCents < rNext.minimumCents)) {
      rNext = vLevel;
    }
  }

  return rNext;
}

/// Où se place le brut du bulletin par rapport au minimum.
enum MinimumVerdict { above, below }

class ConventionMinimum {
  const ConventionMinimum({
    required this.level,
    required this.dueCents,
    required this.verdict,
    this.grossCents,
  });

  final ConventionLevel level;

  /// Le minimum dû : celui de la grille, ou le SMIC s'il est plus haut.
  final int dueCents;

  /// Le brut du dernier bulletin ; null sans bulletin chiffré.
  final int? grossCents;
  final MinimumVerdict? verdict;

  /// Ce qu'il manque au brut pour atteindre le minimum ; 0 quand il l'atteint.
  int get gapCents => grossCents == null || grossCents! >= dueCents ? 0 : dueCents - grossCents!;

  /// Vrai quand le SMIC relève le minimum de la grille.
  bool get raisedBySmic => dueCents > level.minimumCents;
}

/// Le minimum Syntec du poste [pJob] au jour [pNow], comparé au [pGrossCents] du dernier bulletin.
/// Null hors Syntec ou quand le coefficient n'est pas un niveau de la grille. Le brut compte les
/// primes, et la grille vaut pour un temps plein : un brut en dessous se vérifie, il ne se juge pas.
ConventionMinimum? syntecMinimum(JobFacts pJob, int? pGrossCents, DateTime pNow) {
  if (!isSyntec(pJob.convention)) {
    return null;
  }
  final vLevel = syntecLevel(pJob.coefficient);
  if (vLevel == null) {
    return null;
  }
  var vDue = vLevel.minimumCents;
  for (final (vSince, vAmount) in _smic) {
    if (!pNow.isBefore(vSince) && vAmount > vDue) {
      vDue = vAmount;
    }
  }

  return ConventionMinimum(
    level: vLevel,
    dueCents: vDue,
    grossCents: pGrossCents,
    verdict: pGrossCents == null
        ? null
        : (pGrossCents >= vDue ? MinimumVerdict.above : MinimumVerdict.below),
  );
}
