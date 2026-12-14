import 'statement.dart';

final _transaction = RegExp(
  r'^\s*(\d{2}/\d{2}/\d{4})\s+\d{2}/\d{2}/\d{4}\s+(.*?)\s{2,}(?:\*\s+)?(\d[\d.]*,\d{2})$',
);
final _startsWithDate = RegExp(r'^\s*\d{2}/\d{2}/\d{4}');
final _notDetail = RegExp(
  r'r[ée]f\s*:|solde|information|vous disposez|m[êe]me commer|votre espace|relev[ée]|'
  r'sous r[ée]serve|garantie|date valeur|^\s*page\b',
  caseSensitive: false,
);
final _cardPayment = RegExp(r'^PAIEMENT\s+(CB|PSC)\b', caseSensitive: false);
final _securities = RegExp(r'^(ACHAT|VENTE|COUPONS?|DIVIDENDES?|SOUSCRIPTION)\b');
final _cardSuffix = RegExp(r'\s+CARTE\s*\*{0,2}\s*\d*\s*$');

/// Lit le texte d'un relevé PDF extrait en gardant la mise en page (une ligne par opération :
/// date, date de valeur, libellé, montant). Une opération est un débit ou un crédit selon la
/// colonne où se termine son montant, comparée à l'en-tête « Débit EUROS / Crédit EUROS » de la
/// page. Pour un paiement par carte, le libellé est le nom du commerçant de la ligne suivante.
/// Les opérations sur titres (achat, vente, coupons) et les lignes sans en-tête sont écartées.
StatementImport parseLayoutStatement(String pText) {
  final vRows = pText.split(RegExp(r'\r?\n'));
  final rLines = <StatementLine>[];
  var vSkipped = 0;
  var vCreditStart = -1;
  var vIndex = 0;
  while (vIndex < vRows.length) {
    final vRow = vRows[vIndex].trimRight();
    vIndex++;
    final vCreditAt = vRow.indexOf('Crédit EUROS');
    if (vRow.contains('Débit EUROS') && vCreditAt >= 0) {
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
