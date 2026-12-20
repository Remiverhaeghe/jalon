/// Relevé PDF dont le texte a perdu sa mise en page : une opération par ligne, « date date libellé
/// montant » séparés par une seule espace, sans colonne « Débit » ni « Crédit » à comparer. Le sens
/// de chaque opération se devine alors au libellé (paiement, prélèvement : débit ; virement reçu,
/// remise : crédit), puis se corrige avec les soldes du relevé : entre deux soldes, la somme des
/// opérations doit retomber sur l'écart. Quand elle ne tombe juste ni après le libellé ni après
/// le retournement d'une ou de deux opérations, l'intervalle est compté « non résolu » et
/// l'appelant le signale.
library;

import 'statement.dart';
import 'statement_pdf.dart';
import 'statement_shape.dart';

final _flatTransaction = RegExp(
  r'^\s*(\d{2}/\d{2}/\d{4})\s+\d{2}/\d{2}/\d{4}\s+(.+?)\s+'
  r'(\d{1,3}(?:[.\u00a0]\d{3})*,\d{2}|\d+,\d{2})\s*$',
);

// Opération dont le montant n'est pas sur la même ligne : il vient seul, un peu plus bas.
final _flatOpen = RegExp(r'^\s*(\d{2}/\d{2}/\d{4})\s+\d{2}/\d{2}/\d{4}\s+(\S.*?)\s*$');

final _loneAmount = RegExp(r'^\s*(\d{1,3}(?:[.\u00a0 ]\d{3})*,\d{2}|\d+,\d{2})\s*$');

// Fin d'une opération ouverte : la suite du libellé et le montant, parfois collé au dernier mot.
final _flatTail = RegExp(
  r'^\s*(.*?[^\d.,\u00a0\s])\s*(\d{1,3}(?:[.\u00a0]\d{3})*,\d{2}|\d+,\d{2})\s*$',
);

final _creditWords = RegExp(
  r'\b(VIR(?:EMENT)?\s+(?:SEPA\s+|INST(?:ANTANE)?\s+)?RE[CÇ]U|VIR(?:EMENT)?\s+DE\b|REMISE|'
  r'REMBOURSEMENT|AVOIR|DEPOT|D[ÉE]P[ÔO]T|SALAIRE|ANNULATION|ENCAISSEMENT|'
  r'INT[ÉE]R[ÊE]TS?\s+CR[ÉE]DITEURS?|VERSEMENT)\b',
  caseSensitive: false,
);

final _titles = RegExp(r'^(ACHAT|VENTE|COUPONS?|DIVIDENDES?|SOUSCRIPTION)\b');

/// Lecture d'un relevé sans mise en page, avec ce que le contrôle des soldes en dit.
class FlatStatement {
  const FlatStatement({
    required this.statement,
    required this.checked,
    required this.failed,
    required this.corrected,
    this.unread = const [],
  });

  final StatementImport statement;

  /// Formes (sans contenu) des lignes à date qui n'ont pas donné d'opération.
  final List<String> unread;

  /// Intervalles entre deux soldes dont la somme est juste.
  final int checked;

  /// Intervalles dont la somme ne tombe juste d'aucune façon.
  final int failed;

  /// Opérations dont le sens a été retourné pour faire tomber la somme juste.
  final int corrected;
}

class _Row {
  _Row(this.date, this.label, this.cents, this.credit);

  final DateTime date;
  final String label;
  final int cents;
  bool credit;

  int get signed => credit ? cents : -cents;
}

/// Retourne le sens d'une ou deux opérations de [pRows] pour que leur somme soit [pTarget] ; rend
/// le nombre retourné, ou -1 quand rien ne convient.
int _fix(List<_Row> pRows, int pTarget) {
  final vSum = pRows.fold<int>(0, (pAcc, pRow) => pAcc + pRow.signed);
  final vGap = pTarget - vSum;
  if (vGap == 0) {
    return 0;
  }
  for (final vRow in pRows) {
    if (vGap == -2 * vRow.signed) {
      vRow.credit = !vRow.credit;

      return 1;
    }
  }
  for (var vA = 0; vA < pRows.length; vA++) {
    for (var vB = vA + 1; vB < pRows.length; vB++) {
      if (vGap == -2 * (pRows[vA].signed + pRows[vB].signed)) {
        pRows[vA].credit = !pRows[vA].credit;
        pRows[vB].credit = !pRows[vB].credit;

        return 2;
      }
    }
  }

  return -1;
}

/// Lit [pText] ligne à ligne ; les opérations sur titres sont écartées, comme en mise en page.
FlatStatement parseFlatStatement(String pText) {
  final vAll = <_Row>[];
  var vSegment = <_Row>[];
  var vSkipped = 0;
  var vChecked = 0;
  var vFailed = 0;
  var vCorrected = 0;
  int? vPrevious;
  final vUnread = <String>[];
  ({String date, String label})? vPending;
  var vPendingLines = 0;
  void add(String pDate, String pLabelText, String pAmount) {
    final vLabel = pLabelText.replaceAll(RegExp(r'\s+'), ' ').trim();
    final vDate = parseStatementDate(pDate);
    final vAbs = parseSignedCents(pAmount);
    if (vDate == null || vAbs == null || _titles.hasMatch(vLabel)) {
      vSkipped++;

      return;
    }
    final vParsed = _Row(vDate, vLabel, vAbs, _creditWords.hasMatch(vLabel));
    vAll.add(vParsed);
    vSegment.add(vParsed);
  }

  void dropPending() {
    if (vPending != null) {
      vUnread.add(lineShape(vPending!.label));
      vPending = null;
      vPendingLines = 0;
    }
  }

  for (final vRaw in pText.split(RegExp(r'\r?\n'))) {
    final vRow = vRaw.trimRight();
    final vBalance = statementBalanceOf(vRow);
    if (vBalance != null) {
      dropPending();
      if (vPrevious != null && vSegment.isNotEmpty) {
        final vFlips = _fix(vSegment, vBalance - vPrevious);
        if (vFlips < 0) {
          vFailed++;
        } else {
          vChecked++;
          vCorrected += vFlips;
        }
      }
      vPrevious = vBalance;
      vSegment = [];
      continue;
    }
    if (_flatTransaction.firstMatch(vRow) case final RegExpMatch vMatch) {
      dropPending();
      add(vMatch[1]!, vMatch[2]!, vMatch[3]!);
    } else if (_flatOpen.firstMatch(vRow) case final RegExpMatch vOpen) {
      dropPending();
      if (_flatTail.firstMatch(vOpen[2]!) case final RegExpMatch vGlued) {
        // Montant collé au dernier mot, sur la même ligne : « … MARCHAND12,50 »
        add(vOpen[1]!, vGlued[1]!, vGlued[2]!);
      } else {
        vPending = (date: vOpen[1]!, label: vOpen[2]!);
        vPendingLines = 0;
      }
    } else if (_loneAmount.firstMatch(vRow) case final RegExpMatch vLone when vPending != null) {
      final vOpen = vPending!;
      vPending = null;
      add(vOpen.date, vOpen.label, vLone[1]!.replaceAll(' ', ''));
    } else if (vPending != null && vPendingLines == 0) {
      // La ligne qui suit une opération ouverte porte la fin du libellé et le montant.
      vPendingLines++;
      if (_flatTail.firstMatch(vRow) case final RegExpMatch vTail) {
        final vOpen = vPending!;
        vPending = null;
        add(vOpen.date, '${vOpen.label} ${vTail[1]}', vTail[2]!);
      }
    }
  }

  dropPending();

  return FlatStatement(
    statement: StatementImport(
      lines: [
        for (final vRow in vAll)
          StatementLine(date: vRow.date, label: vRow.label, cents: vRow.signed),
      ],
      skipped: vSkipped,
    ),
    checked: vChecked,
    failed: vFailed,
    corrected: vCorrected,
    unread: vUnread.toSet().take(6).toList(),
  );
}
