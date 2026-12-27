/// Avis d'impôt d'une année à l'autre : le revenu et l'impôt de chaque année saisis, avec l'écart
/// avec l'année d'avant. Les valeurs sont saisies à la main d'après l'avis ; elles restent sur le
/// téléphone.
library;

class TaxNotice {
  const TaxNotice({required this.year, required this.incomeCents, required this.taxCents});

  /// Année des revenus déclarés.
  final int year;
  final int incomeCents;
  final int taxCents;

  /// Impôt sur revenu en pourcentage, 0 sans revenu.
  double get ratePercent => incomeCents <= 0 ? 0 : taxCents / incomeCents * 100;

  Map<String, Object?> toJson() => {'y': year, 'i': incomeCents, 't': taxCents};

  static TaxNotice? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vYear = pJson['y'];
    final vIncome = pJson['i'];
    final vTax = pJson['t'];
    if (vYear is! int || vIncome is! int || vTax is! int) {
      return null;
    }

    return TaxNotice(year: vYear, incomeCents: vIncome, taxCents: vTax);
  }
}

List<TaxNotice> taxNoticesFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (TaxNotice.fromJson(vRaw) case final TaxNotice vOne) vOne,
];

List<Object?> taxNoticesToJson(List<TaxNotice> pNotices) => [
  for (final vOne in pNotices) vOne.toJson(),
];

/// [pNotices] avec l'avis de [pNew] posé : il remplace celui de la même année ; trié par année.
List<TaxNotice> withNotice(List<TaxNotice> pNotices, TaxNotice pNew) =>
    [
      for (final vOne in pNotices)
        if (vOne.year != pNew.year) vOne,
      pNew,
    ]..sort((pA, pB) => pA.year.compareTo(pB.year));

/// Un avis et son écart avec l'année d'avant (null sans année d'avant).
class TaxChange {
  const TaxChange({required this.notice, this.incomeDeltaCents, this.taxDeltaCents});

  final TaxNotice notice;
  final int? incomeDeltaCents;
  final int? taxDeltaCents;
}

/// Les avis du plus récent au plus ancien, chacun avec son écart face à l'année juste avant ; il
/// faut que cette année soit celle d'avant (pas de trou) pour comparer.
List<TaxChange> taxChanges(List<TaxNotice> pNotices) {
  final vSorted = [...pNotices]..sort((pA, pB) => pA.year.compareTo(pB.year));
  final rChanges = <TaxChange>[];
  for (var vIndex = 0; vIndex < vSorted.length; vIndex++) {
    final vNow = vSorted[vIndex];
    final vBefore = vIndex > 0 && vSorted[vIndex - 1].year == vNow.year - 1
        ? vSorted[vIndex - 1]
        : null;
    rChanges.add(
      TaxChange(
        notice: vNow,
        incomeDeltaCents: vBefore == null ? null : vNow.incomeCents - vBefore.incomeCents,
        taxDeltaCents: vBefore == null ? null : vNow.taxCents - vBefore.taxCents,
      ),
    );
  }

  return rChanges.reversed.toList();
}
