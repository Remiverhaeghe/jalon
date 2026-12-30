import 'statement.dart';

final _transaction = RegExp(
  r'^\s*(\d{2}/\d{2}/\d{4})\s+\d{2}/\d{2}/\d{4}\s+(.*?)\s{2,}(?:\*\s+)?(\d[\d. ]*,\d{2})$',
);
final _startsWithDate = RegExp(r'^\s*\d{2}/\d{2}/\d{4}');
final _notDetail = RegExp(
  r'r[ée]f\s*:|solde|information|vous disposez|m[êe]me commer|votre espace|relev[ée]|'
  r'sous r[ée]serve|garantie|date valeur|^\s*page\b',
  caseSensitive: false,
);
final _cardPayment = RegExp(r'^PAIEMENT\s+(CB|PSC)\b', caseSensitive: false);
final _securities = RegExp(r'^(ACHAT|VENTE|COUPONS?|DIVIDENDES?|SOUSCRIPTION)\b');
final _headerDebit = RegExp(r'D[ée]bit(?:\s+EUROS)?');
final _headerCredit = RegExp(r'Cr[ée]dit(?:\s+EUROS)?');
final _cardSuffix = RegExp(r'\s+CARTE\s*\*{0,2}\s*\d*\s*$');

/// Position de la colonne « Crédit » si la ligne est l'en-tête d'un relevé (« Débit » puis
/// « Crédit », avec ou sans « EUROS »), sinon -1. Une ligne d'opération n'est jamais un en-tête.
int layoutCreditColumn(String pRow) {
  if (_startsWithDate.hasMatch(pRow)) {
    return -1;
  }
  final vDebit = _headerDebit.firstMatch(pRow);
  if (vDebit == null) {
    return -1;
  }
  final vCredit = _headerCredit.firstMatch(pRow.substring(vDebit.end));

  return vCredit == null ? -1 : vDebit.end + vCredit.start;
}

/// Position de la colonne « Crédit » du premier en-tête du texte, -1 sans en-tête. Une opération
/// qui précède l'en-tête (suite de la page d'avant) se lit avec les colonnes du relevé plutôt que
/// d'être écartée, ce qui fausserait le contrôle des soldes.
int _firstCreditColumn(List<String> pRows) {
  for (final vRow in pRows) {
    final vAt = layoutCreditColumn(vRow);
    if (vAt >= 0) {
      return vAt;
    }
  }

  return -1;
}

/// Vrai quand le texte contient l'en-tête d'un relevé PDF lu en mise en page.
bool isLayoutStatement(String pText) {
  return pText.split(RegExp(r'\r?\n')).any((pRow) => layoutCreditColumn(pRow) >= 0);
}

/// Lit le texte d'un relevé PDF extrait en gardant la mise en page (une ligne par opération :
/// date, date de valeur, libellé, montant). Une opération est un débit ou un crédit selon la
/// colonne où se termine son montant, comparée à l'en-tête « Débit / Crédit » de la
/// page. Pour un paiement par carte, le libellé est le nom du commerçant de la ligne suivante.
/// Les opérations sur titres (achat, vente, coupons) et les lignes sans en-tête sont écartées.
StatementImport parseLayoutStatement(String pText) {
  final vRows = pText.split(RegExp(r'\r?\n'));
  final rLines = <StatementLine>[];
  var vSkipped = 0;
  var vCreditStart = _firstCreditColumn(vRows);
  var vIndex = 0;
  while (vIndex < vRows.length) {
    final vRow = vRows[vIndex].trimRight();
    vIndex++;
    final vCreditAt = layoutCreditColumn(vRow);
    if (vCreditAt >= 0) {
      vCreditStart = vCreditAt;
      continue;
    }
    final vMatch = _transaction.firstMatch(vRow);
    if (vMatch == null) {
      continue;
    }
    final vDetails = <String>[];
    while (vIndex < vRows.length && vDetails.length < 2) {
      final vNext = vRows[vIndex].trimRight();
      final vIndented = vNext.length - vNext.trimLeft().length >= 10;
      if (vNext.trim().isEmpty ||
          !vIndented ||
          _startsWithDate.hasMatch(vNext) ||
          _notDetail.hasMatch(vNext)) {
        break;
      }
      vDetails.add(vNext.trim());
      vIndex++;
    }
    final vMain = vMatch[2]!.replaceAll(RegExp(r'\s+'), ' ').trim();
    final vDate = parseStatementDate(vMatch[1]!);
    final vAbs = parseSignedCents(vMatch[3]!);
    if (vDate == null || vAbs == null || vCreditStart < 0 || _securities.hasMatch(vMain)) {
      vSkipped++;
      continue;
    }
    var vLabel = vMain;
    if (_cardPayment.hasMatch(vMain) && vDetails.isNotEmpty) {
      final vShop = vDetails.first.replaceAll(_cardSuffix, '').replaceAll(RegExp(r'\s+'), ' ');
      if (vShop.trim().isNotEmpty) {
        vLabel = vShop.trim();
      }
    }
    final vCredit = vRow.length > vCreditStart;
    rLines.add(StatementLine(date: vDate, label: vLabel, cents: vCredit ? vAbs : -vAbs));
  }

  return StatementImport(lines: rLines, skipped: vSkipped);
}

final _balance = RegExp(
  r'SOLDE\s+(CREDITEUR|DEBITEUR)\s+AU\s+\d{2}/\d{2}/\d{4}\s+(\d[\d.]*,\d{2})\s*$',
);

// « SOLDE PRÉCÉDENT » / « NOUVEAU SOLDE », avec ou sans date ; montant négatif par « - » devant ou
// « D », « DB » derrière (un « + » devant ou des étoiles autour, comme à la Société Générale, sont
// admis), milliers séparés par un point ou une espace.
final _balanceNamed = RegExp(
  r'(?:SOLDE\s+PR[EÉ]C[EÉ]DENT|ANCIEN\s+SOLDE|NOUVEAU\s+SOLDE)(?:\s+AU\s+\d{2}/\d{2}/\d{4}\s*|\s+)'
  r'([-+]\s?)?(\d[\d. \u00a0]*,\d{2})(?:\s*(D|DB|DEBIT|DEBITEUR|C|CR|CREDIT|CREDITEUR))?'
  r'(?:\s*\*+)?\s*$',
  caseSensitive: false,
);

/// Valeur en centimes d'une ligne de solde, négative si débiteur ; null si ce n'est pas un solde.
int? _balanceValue(String pRow) {
  final vDated = _balance.firstMatch(pRow);
  if (vDated != null) {
    final vAbs = parseSignedCents(vDated[2]!) ?? 0;

    return vDated[1] == 'DEBITEUR' ? -vAbs : vAbs;
  }
  final vNamed = _balanceNamed.firstMatch(pRow);
  if (vNamed == null) {
    return null;
  }
  final vAbs = parseSignedCents(vNamed[2]!) ?? 0;
  final vSuffix = (vNamed[3] ?? '').toUpperCase();

  return (vNamed[1] ?? '').startsWith('-') || vSuffix.startsWith('D') ? -vAbs : vAbs;
}

/// Valeur en centimes d'une ligne de solde (négative si débiteur) ; null si ce n'est pas un solde.
int? statementBalanceOf(String pRow) => _balanceValue(pRow);

/// Résultat du contrôle des soldes d'un relevé : combien d'intervalles entre deux soldes
/// concordent avec les opérations lues, combien ne concordent pas, combien ne se jugent pas.
class BalanceCheck {
  const BalanceCheck({
    required this.checked,
    required this.failed,
    required this.unknown,
    this.hints = const [],
  });

  final int checked;
  final int failed;
  final int unknown;

  /// Pour chaque intervalle faux, ce qu'on peut en dire sans montant : nombre d'opérations, lignes
  /// à date non lues, lignes à deux montants, et si l'écart est celui d'une opération (sens inversé
  /// ou opération en trop ou manquante). Sert au journal, jamais au contenu.
  final List<String> hints;

  /// Vrai quand au moins un intervalle a été contrôlé et que tous concordent.
  bool get ok => checked > 0 && failed == 0;
}

/// Contrôle la lecture d'un relevé : entre deux lignes « SOLDE … AU » consécutives, le premier
/// solde plus les opérations lues doit donner le second. Les intervalles sans opération (autre
/// compte) sont ignorés, ceux avec des opérations sur titres ne se jugent pas.
BalanceCheck checkLayoutBalances(String pText) {
  var vChecked = 0;
  var vFailed = 0;
  var vUnknown = 0;
  int? vPrevious;
  var vMoves = 0;
  var vOps = 0;
  var vTitles = 0;
  final vSigned = <int>[];
  var vUnreadDated = 0;
  var vTwoAmounts = 0;
  final rHints = <String>[];
  final vAllRows = pText.split(RegExp(r'\r?\n'));
  var vCreditStart = _firstCreditColumn(vAllRows);
  for (final vRaw in vAllRows) {
    final vRow = vRaw.trimRight();
    final vCreditAt = layoutCreditColumn(vRow);
    if (vCreditAt >= 0) {
      vCreditStart = vCreditAt;
      continue;
    }
    final vValue = _balanceValue(vRow);
    if (vValue != null) {
      if (vPrevious != null && vOps > 0) {
        if (vTitles > 0) {
          vUnknown++;
        } else {
          vChecked++;
          if (vPrevious + vMoves != vValue) {
            vFailed++;
            rHints.add(
              _hint(
                vChecked,
                vValue - (vPrevious + vMoves),
                vSigned,
                vUnreadDated,
                vTwoAmounts,
              ),
            );
          }
        }
      }
      vPrevious = vValue;
      vMoves = 0;
      vOps = 0;
      vTitles = 0;
      vSigned.clear();
      vUnreadDated = 0;
      vTwoAmounts = 0;
      continue;
    }
    final vMatch = _transaction.firstMatch(vRow);
    if (vMatch == null || vCreditStart < 0) {
      if (vMatch == null && _startsWithDate.hasMatch(vRow)) {
        vUnreadDated++;
      }
      continue;
    }
    if (_twoAmounts.hasMatch(vRow)) {
      vTwoAmounts++;
    }
    if (_securities.hasMatch(vMatch[2]!.trim())) {
      vTitles++;
      continue;
    }
    final vAmount = parseSignedCents(vMatch[3]!);
    if (vAmount == null) {
      continue;
    }
    final vSignedAmount = vRow.length > vCreditStart ? vAmount : -vAmount;
    vMoves += vSignedAmount;
    vSigned.add(vSignedAmount);
    vOps++;
  }

  return BalanceCheck(checked: vChecked, failed: vFailed, unknown: vUnknown, hints: rHints);
}

final _twoAmounts = RegExp(r'\d,\d{2}\s{2,}(?:\*\s+)?\d[\d. ]*,\d{2}\s*$');

/// Ce qu'on peut dire d'un intervalle faux, sans écrire un seul montant : [pGap] est l'écart entre
/// le solde lu et le solde calculé, [pSigned] les opérations lues (crédit positif).
String _hint(int pInterval, int pGap, List<int> pSigned, int pUnread, int pTwo) {
  var vCause = 'écart sans lien avec une opération';
  for (var vAt = 0; vAt < pSigned.length; vAt++) {
    if (pGap == -pSigned[vAt]) {
      vCause = 'écart = une opération lue en trop (rang ${vAt + 1})';
      break;
    }
    if (pGap == pSigned[vAt]) {
      vCause = 'écart = le montant d\'une opération lue, à compter en plus (rang ${vAt + 1})';
      break;
    }
    if (pGap == -2 * pSigned[vAt]) {
      vCause = 'écart = le double d\'une opération (sens inversé, rang ${vAt + 1})';
      break;
    }
  }

  return 'intervalle $pInterval : ${pSigned.length} opérations, $pUnread lignes datées non lues, '
      '$pTwo lignes à deux montants, $vCause';
}
