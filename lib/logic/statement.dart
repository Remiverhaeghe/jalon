import 'item.dart';

/// Une ligne d'un relevé de compte : le jour, le libellé de la banque et le montant en centimes
/// (négatif pour une dépense, positif pour une entrée d'argent).
class StatementLine {
  const StatementLine({required this.date, required this.label, required this.cents});

  final DateTime date;
  final String label;
  final int cents;

  Map<String, Object?> toJson() => {'date': dateToJson(date), 'label': label, 'cents': cents};

  static StatementLine? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vDate = dateFromJson(pJson['date']);
    final vLabel = pJson['label'];
    final vCents = pJson['cents'];
    if (vDate == null || vLabel is! String || vCents is! int) {
      return null;
    }

    return StatementLine(date: vDate, label: vLabel, cents: vCents);
  }
}

/// Résultat de la lecture d'un fichier : les lignes comprises et le nombre de lignes écartées.
class StatementImport {
  const StatementImport({required this.lines, required this.skipped});

  final List<StatementLine> lines;
  final int skipped;
}

const _accents = {
  'à': 'a',
  'â': 'a',
  'ä': 'a',
  'é': 'e',
  'è': 'e',
  'ê': 'e',
  'ë': 'e',
  'î': 'i',
  'ï': 'i',
  'ô': 'o',
  'ö': 'o',
  'ù': 'u',
  'û': 'u',
  'ü': 'u',
  'ç': 'c',
  'ÿ': 'y',
  'œ': 'oe',
};

/// Texte en minuscules, sans accents, les signes remplacés par des espaces : sert à comparer des
/// libellés de banque.
String normalizeLabel(String pText) {
  final vBuffer = StringBuffer();
  for (final vChar in pText.toLowerCase().split('')) {
    vBuffer.write(_accents[vChar] ?? vChar);
  }

  return vBuffer.toString().replaceAll(RegExp('[^a-z0-9]+'), ' ').trim();
}

const _noiseWords = {
  'carte',
  'cb',
  'prlv',
  'prelevement',
  'sepa',
  'paiement',
  'vir',
  'virement',
  'facture',
  'achat',
  'retrait',
  'de',
  'du',
  'la',
  'le',
  'les',
  'des',
  'et',
  'pour',
  'par',
  'sur',
  'ref',
  'mandat',
};

/// Clé d'un commerçant : le début du libellé sans les mots de banque ni les numéros, pour que
/// « PRLV SEPA STREAMING 12/11 » et « PRLV SEPA STREAMING 12/12 » se rejoignent.
String merchantKey(String pLabel) {
  final vWords = [
    for (final vWord in normalizeLabel(pLabel).split(' '))
      if (vWord.length > 1 && !_noiseWords.contains(vWord) && !RegExp('[0-9]').hasMatch(vWord))
        vWord,
  ];

  return vWords.take(3).join(' ');
}

/// Lit un montant (« -38,40 », « 1 138,44 », « 1.234,56 », « (12.5) ») en centimes ; null quand
/// ce n'en est pas un.
int? parseSignedCents(String pText) {
  var vText = pText.replaceAll(RegExp('[\\s €]'), '');
  if (vText.isEmpty) {
    return null;
  }
  var vNegative = false;
  if (vText.startsWith('(') && vText.endsWith(')')) {
    vNegative = true;
    vText = vText.substring(1, vText.length - 1);
  }
  if (vText.startsWith('-') || vText.startsWith('−')) {
    vNegative = true;
    vText = vText.substring(1);
  } else if (vText.startsWith('+')) {
    vText = vText.substring(1);
  }
  final vSep = vText.lastIndexOf(RegExp('[.,]'));
  var vInt = vText;
  var vDec = '';
  if (vSep >= 0 && vText.length - vSep - 1 >= 1 && vText.length - vSep - 1 <= 2) {
    vInt = vText.substring(0, vSep);
    vDec = vText.substring(vSep + 1);
  }
  vInt = vInt.replaceAll(RegExp('[.,]'), '');
  if (vInt.isEmpty && vDec.isNotEmpty) {
    vInt = '0';
  }
  if (!RegExp(r'^\d+$').hasMatch(vInt) || (vDec.isNotEmpty && !RegExp(r'^\d+$').hasMatch(vDec))) {
    return null;
  }
  final vCents = int.parse(vInt) * 100 + (vDec.isEmpty ? 0 : int.parse(vDec.padRight(2, '0')));

  return vNegative ? -vCents : vCents;
}

/// Lit un jour écrit « 14/12/2026 », « 14-12-26 », « 14.12.2026 » ou « 2026-12-14 » ; null sinon.
DateTime? parseStatementDate(String pText) {
  final vText = pText.trim();
  int? vYear;
  int? vMonth;
  int? vDay;
  final vIso = RegExp(r'^(\d{4})-(\d{1,2})-(\d{1,2})').firstMatch(vText);
  final vFrench = RegExp(r'^(\d{1,2})[/.\-](\d{1,2})[/.\-](\d{4}|\d{2})(?!\d)').firstMatch(vText);
  if (vIso != null) {
    vYear = int.parse(vIso[1]!);
    vMonth = int.parse(vIso[2]!);
    vDay = int.parse(vIso[3]!);
  } else if (vFrench != null) {
    vDay = int.parse(vFrench[1]!);
    vMonth = int.parse(vFrench[2]!);
    final vRaw = int.parse(vFrench[3]!);
    vYear = vFrench[3]!.length == 2 ? 2000 + vRaw : vRaw;
  }
  if (vYear == null || vMonth == null || vDay == null) {
    return null;
  }
  final vDate = DateTime(vYear, vMonth, vDay);

  return vDate.month == vMonth && vDate.day == vDay ? vDate : null;
}

List<List<String>> _splitRows(String pText, String pSep) {
  final rRows = <List<String>>[];
  var vRow = <String>[];
  final vCell = StringBuffer();
  var vQuoted = false;

  void endCell() {
    vRow.add(vCell.toString());
    vCell.clear();
  }

  void endRow() {
    endCell();
    if (vRow.any((pCell) => pCell.trim().isNotEmpty)) {
      rRows.add(vRow);
    }
    vRow = <String>[];
  }

  var vIndex = 0;
  while (vIndex < pText.length) {
    final vChar = pText[vIndex];
    if (vQuoted) {
      if (vChar == '"' && vIndex + 1 < pText.length && pText[vIndex + 1] == '"') {
        vCell.write('"');
        vIndex++;
      } else if (vChar == '"') {
        vQuoted = false;
      } else {
        vCell.write(vChar);
      }
    } else if (vChar == '"') {
      vQuoted = true;
    } else if (vChar == pSep) {
      endCell();
    } else if (vChar == '\n' || vChar == '\r') {
      if (vChar == '\r' && vIndex + 1 < pText.length && pText[vIndex + 1] == '\n') {
        vIndex++;
      }
      endRow();
    } else {
      vCell.write(vChar);
    }
    vIndex++;
  }
  if (vCell.isNotEmpty || vRow.isNotEmpty) {
    endRow();
  }

  return rRows;
}

String _separator(String pText) {
  final vHead = pText.split('\n').where((pLine) => pLine.trim().isNotEmpty).take(10).join('\n');
  var rBest = ';';
  var vBestCount = -1;
  for (final vSep in [';', '\t', ',']) {
    final vCount = vSep.allMatches(vHead).length;
    if (vCount > vBestCount) {
      rBest = vSep;
      vBestCount = vCount;
    }
  }

  return rBest;
}

int _find(List<String> pCells, bool Function(String) pTest) => pCells.indexWhere(pTest);

/// Lit un export CSV de banque : séparateur (point-virgule, virgule ou tabulation) reconnu, ligne
/// d'en-tête cherchée (date, libellé, montant ou débit et crédit), colonnes par défaut date,
/// libellé, montant sinon. Les lignes sans date ou sans montant sont comptées dans `skipped`.
StatementImport parseStatementCsv(String pText) {
  final vText = pText.replaceAll('﻿', '');
  final vRows = _splitRows(vText, _separator(vText));
  var vStart = 0;
  var vDate = 0;
  var vLabel = 1;
  var vAmount = 2;
  var vDebit = -1;
  var vCredit = -1;
  for (var vIndex = 0; vIndex < vRows.length && vIndex < 15; vIndex++) {
    final vCells = vRows[vIndex].map(normalizeLabel).toList();
    final vDateAt = _find(vCells, (pCell) => pCell.contains('date') && !pCell.contains('valeur'));
    final vDateFallback = _find(vCells, (pCell) => pCell.contains('date'));
    final vLabelAt = _find(
      vCells,
      (pCell) =>
          !pCell.contains('date') &&
          RegExp('libelle|label|description|operation|detail|intitule').hasMatch(pCell),
    );
    final vAmountAt = _find(vCells, (pCell) => pCell.contains('montant') || pCell == 'amount');
    final vDebitAt = _find(vCells, (pCell) => pCell.contains('debit'));
    final vCreditAt = _find(vCells, (pCell) => pCell.contains('credit'));
    final vFound = vDateAt >= 0 || vDateFallback >= 0;
    if (vFound && vLabelAt >= 0 && (vAmountAt >= 0 || vDebitAt >= 0 || vCreditAt >= 0)) {
      vStart = vIndex + 1;
      vDate = vDateAt >= 0 ? vDateAt : vDateFallback;
      vLabel = vLabelAt;
      vAmount = vAmountAt;
      vDebit = vDebitAt;
      vCredit = vCreditAt;
      break;
    }
  }
  final rLines = <StatementLine>[];
  var vSkipped = 0;
  String cellAt(List<String> pRow, int pIndex) =>
      pIndex >= 0 && pIndex < pRow.length ? pRow[pIndex] : '';
  for (final vRow in vRows.skip(vStart)) {
    final vDay = parseStatementDate(cellAt(vRow, vDate));
    int? vCents;
    if (vAmount >= 0) {
      vCents = parseSignedCents(cellAt(vRow, vAmount));
    } else {
      final vOut = parseSignedCents(cellAt(vRow, vDebit));
      final vIn = parseSignedCents(cellAt(vRow, vCredit));
      if (vOut != null || vIn != null) {
        vCents = (vIn ?? 0).abs() - (vOut ?? 0).abs();
      }
    }
    final vName = cellAt(vRow, vLabel).replaceAll(RegExp(r'\s+'), ' ').trim();
    if (vDay == null || vCents == null || vName.isEmpty) {
      vSkipped++;
      continue;
    }
    rLines.add(StatementLine(date: vDay, label: vName, cents: vCents));
  }

  return StatementImport(lines: rLines, skipped: vSkipped);
}
