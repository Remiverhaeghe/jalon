/// Lecture d'une brochure ou d'une fiche de placement (fonds, produit structuré) : son nom, la
/// durée de placement conseillée, les enveloppes où on peut le loger et la perte en capital. Aucun
/// montant ni numéro n'est gardé : la brochure est un document public, pas un papier de la personne.
library;

import 'tax_notice.dart';

/// Où le placement peut être logé, d'après la brochure.
enum ProductWrapper { lifeInsurance, securities, pea, retirement }

class ProductSheet {
  const ProductSheet({
    required this.name,
    required this.horizonYears,
    this.capitalRisk = false,
    this.structured = false,
    this.wrappers = const {},
    this.holdingId,
  });

  factory ProductSheet.fromJson(Map<String, Object?> pJson) => ProductSheet(
    name: pJson['name'] as String? ?? '',
    horizonYears: pJson['years'] as int? ?? 0,
    capitalRisk: pJson['capital'] == true,
    structured: pJson['structured'] == true,
    wrappers: {
      for (final vOne in (pJson['wrappers'] as List<Object?>? ?? const []))
        ...ProductWrapper.values.where((pWrap) => pWrap.name == vOne),
    },
    holdingId: pJson['holding'] as String?,
  );

  final String name;

  /// Durée de placement conseillée, en années.
  final int horizonYears;

  /// La brochure parle d'un risque de perte en capital.
  final bool capitalRisk;

  /// Titre de créance à formule (remboursement anticipé, protection à l'échéance) plutôt qu'un fonds.
  final bool structured;

  final Set<ProductWrapper> wrappers;

  /// Le placement saisi auquel la fiche est rattachée ; null tant qu'elle ne l'est pas.
  final String? holdingId;

  /// Identifiant stable : le nom sans accents ni majuscules, pour ne ranger qu'une fois la même fiche.
  String get id => foldKeepingLayout(name).replaceAll(RegExp(r'[^a-z0-9]+'), '-');

  ProductSheet withHolding(String? pHoldingId) => ProductSheet(
    name: name,
    horizonYears: horizonYears,
    capitalRisk: capitalRisk,
    structured: structured,
    wrappers: wrappers,
    holdingId: pHoldingId,
  );

  Map<String, Object?> toJson() => {
    'name': name,
    'years': horizonYears,
    'capital': capitalRisk,
    'structured': structured,
    'wrappers': [for (final vOne in wrappers) vOne.name],
    'holding': ?holdingId,
  };
}

final _horizon = [
  RegExp(r"(?:periode|duree) d'investissement (?:minimum )?recommandee\D{0,40}?(\d{1,2}) ans"),
  RegExp(r'duree minimum de placement recommandee de (\d{1,2}) ans'),
];

final _shortCaps = RegExp(r'^[A-Z]{2,4}$');

String _name(List<String> pLines) {
  final vAt = pLines.indexWhere(
    (pLine) => foldKeepingLayout(pLine).contains('documentation commerciale'),
  );
  if (vAt < 0) {
    return '';
  }
  String? vPrefix;
  for (final vLine in pLines.skip(vAt + 1).take(12)) {
    final vText = vLine.trim();
    if (_shortCaps.hasMatch(vText)) {
      vPrefix = vText;
      continue;
    }
    final vLetters = RegExp(r'[A-Za-zÀ-ÿ]').allMatches(vText).length;
    if (vText.length >= 4 &&
        vText.length <= 40 &&
        vLetters >= 4 &&
        !RegExp(r'\d').hasMatch(vText) &&
        !foldKeepingLayout(vText).contains('documentation')) {
      return vPrefix == null ? vText : '$vPrefix $vText';
    }
  }

  return '';
}

/// La fiche que dit le texte [pText] d'une brochure, ou null quand aucune durée conseillée n'y est
/// lue (ce n'est alors pas une brochure de placement).
ProductSheet? readProductSheet(String pText) {
  final vText = foldKeepingLayout(pText).replaceAll('’', "'").replaceAll(RegExp(r'\s+'), ' ');
  int? vYears;
  for (final vPattern in _horizon) {
    final vMatch = vPattern.firstMatch(vText);
    if (vMatch != null) {
      vYears = int.parse(vMatch.group(1)!);
      break;
    }
  }
  if (vYears == null || vYears < 1 || vYears > 40) {
    return null;
  }
  final vHead = vText.length > 3000 ? vText.substring(0, 3000) : vText;

  return ProductSheet(
    name: _name(pText.split(RegExp(r'[\r\n]+'))),
    horizonYears: vYears,
    capitalRisk: vText.contains('perte en capital'),
    structured: vText.contains('titre de creance') || vText.contains('remboursement anticipe'),
    wrappers: {
      if (vHead.contains('assurance vie')) ProductWrapper.lifeInsurance,
      if (vHead.contains('compte titres') || vHead.contains('compte-titres'))
        ProductWrapper.securities,
      if (RegExp(r"\bpea\b|plan d'epargne en actions").hasMatch(vHead)) ProductWrapper.pea,
      if (vHead.contains('contrats retraite') || vHead.contains("plan d'epargne retraite"))
        ProductWrapper.retirement,
    },
  );
}

/// Où en est un placement ouvert le [pOpenedOn] au regard de la durée conseillée.
enum HorizonState { unknown, running, soon, reached }

/// Mois restants avant la fin de la durée conseillée ; négatif une fois dépassée ; null sans date
/// d'ouverture.
int? horizonMonthsLeft(ProductSheet pSheet, DateTime? pOpenedOn, DateTime pNow) {
  if (pOpenedOn == null) {
    return null;
  }

  return (pOpenedOn.year + pSheet.horizonYears - pNow.year) * 12 + pOpenedOn.month - pNow.month;
}

/// Durée conseillée atteinte, bientôt atteinte (douze mois) ou en cours.
HorizonState horizonState(ProductSheet pSheet, DateTime? pOpenedOn, DateTime pNow) {
  final vLeft = horizonMonthsLeft(pSheet, pOpenedOn, pNow);

  return switch (vLeft) {
    null => HorizonState.unknown,
    <= 0 => HorizonState.reached,
    <= 12 => HorizonState.soon,
    _ => HorizonState.running,
  };
}
