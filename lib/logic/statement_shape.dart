/// Forme d'un relevé lu, sans son contenu : pour comprendre pourquoi aucune opération n'est
/// reconnue sans jamais noter un libellé, un montant ou une date. Les chiffres deviennent « 9 »,
/// les mots « a », le reste (barres, virgules, espaces) est gardé tel quel.
library;

final _hasDate = RegExp(r'\d{1,2}[/.\-]\d{1,2}[/.\-]\d{2,4}');
final _endsWithAmount = RegExp(r'\d[,.]\d{2}\s*[-+]?\s*$');

/// Une ligne ramenée à sa forme : « 12/10/2026 PAIEMENT   45,60 » devient « 99/99/9999 a   99,99 ».
String lineShape(String pRow, {int pMax = 100}) {
  final vShape = pRow
      .trimRight()
      .replaceAll(RegExp(r'[0-9]'), '9')
      .replaceAll(RegExp(r'[A-Za-zÀ-ÖØ-öø-ÿ]+'), 'a');
  // Les suites de chiffres longues (numéro de compte) se raccourcissent
  final vShort = vShape.replaceAll(RegExp(r'9{9,}'), '9…9');

  return vShort.length > pMax ? '${vShort.substring(0, pMax)}…' : vShort;
}

/// Résumé d'un texte de relevé : nombre de lignes, de lignes à date, de lignes finissant par un
/// montant, et les [pMax] formes distinctes les plus fréquentes parmi les lignes à date ou à montant.
List<String> statementShape(String pText, {int pMax = 6}) {
  final vRows = pText.split(RegExp(r'\r?\n')).where((pRow) => pRow.trim().isNotEmpty).toList();
  final vCandidates = [
    for (final vRow in vRows)
      if (_hasDate.hasMatch(vRow) || _endsWithAmount.hasMatch(vRow)) vRow,
  ];
  final vCounts = <String, int>{};
  for (final vRow in vCandidates) {
    vCounts.update(lineShape(vRow), (pCount) => pCount + 1, ifAbsent: () => 1);
  }
  final vTop = vCounts.entries.toList()..sort((pA, pB) => pB.value.compareTo(pA.value));

  return [
    '${vRows.length} lignes, ${vRows.where(_hasDate.hasMatch).length} avec une date, '
        '${vRows.where(_endsWithAmount.hasMatch).length} finissant par un montant',
    for (final vEntry in vTop.take(pMax)) '${vEntry.value} × « ${vEntry.key} »',
  ];
}

final _headRow = RegExp(r'solde|d[ée]bit|cr[ée]dit|ancien|nouveau', caseSensitive: false);

/// Formes des lignes d'en-tête et de solde (« Débit », « Crédit », « SOLDE… ») : elles disent où
/// se trouvent les colonnes et comment s'écrivent les soldes, sans en noter le contenu.
List<String> statementHeadShapes(String pText, {int pMax = 6}) {
  final vSeen = <String>{};

  return [
    for (final vRow in pText.split(RegExp(r'\r?\n')))
      if (_headRow.hasMatch(vRow) && vSeen.add(lineShape(vRow)) && vSeen.length <= pMax)
        'en-tête : ${lineShape(vRow)}',
  ];
}
