/// Lecture d'un tableau d'amortissement de prêt : le nom, le taux, le capital restant dû à la
/// première échéance, le nombre d'échéances et la mensualité. Aucun numéro de prêt, de compte ni
/// nom n'est gardé.
library;

import 'euro_amount.dart';
import 'tax_notice.dart';

/// Ce que dit un tableau d'amortissement. [monthlyCents] est l'échéance assurance comprise.
/// [insuranceCents] et [interestCents] sont les totaux de la colonne assurance (groupe et frais) et de
/// la colonne intérêts sur toutes les échéances.
typedef LoanSchedule = ({
  String name,
  int principalCents,
  int rateBp,
  int months,
  DateTime firstPayment,
  int monthlyCents,
  int insuranceCents,
  int interestCents,
});

final _rate = RegExp(r'taux fixe actuel[^:]*:\s*(\d+),(\d{1,2})\s*%');
final _row = RegExp(r'^\s*(\d{2})/(\d{2})/(\d{4})((?:\s{2,}\d[\d ]*,\d{2}){5})\s*$');

/// Le tableau d'amortissement lu dans [pText] ; null quand le texte n'en est pas un ou que ses
/// lignes ne se lisent pas.
LoanSchedule? readLoanSchedule(String pText) {
  final vFolded = foldKeepingLayout(pText);
  final vRate = _rate.firstMatch(vFolded);
  if (vRate == null || !vFolded.contains('credit accorde')) {
    return null;
  }
  final vSeen = <DateTime>{};
  final vRows = <({DateTime date, int capitalDue, int payment, int interest, int insurance})>[];
  for (final vLine in vFolded.split('\n')) {
    final vMatch = _row.firstMatch(vLine);
    if (vMatch == null) {
      continue;
    }
    final vDate = DateTime(
      int.parse(vMatch.group(3)!),
      int.parse(vMatch.group(2)!),
      int.parse(vMatch.group(1)!),
    );
    final vAmounts = [
      for (final vCell in vMatch.group(4)!.trim().split(RegExp(r'\s{2,}'))) parseEuroCents(vCell),
    ];
    if (vAmounts.contains(null) || !vSeen.add(vDate)) {
      continue;
    }
    vRows.add((
      date: vDate,
      capitalDue: vAmounts[0]!,
      payment: vAmounts[4]!,
      interest: vAmounts[2]!,
      insurance: vAmounts[3]!,
    ));
  }
  if (vRows.isEmpty) {
    return null;
  }
  vRows.sort((pA, pB) => pA.date.compareTo(pB.date));
  final vFirst = vRows.first;
  final vRateBp = int.parse(vRate.group(1)!) * 100 + int.parse(vRate.group(2)!.padRight(2, '0'));

  return (
    name: _nameOf(pText),
    principalCents: vFirst.capitalDue,
    rateBp: vRateBp,
    months: vRows.length,
    firstPayment: vFirst.date,
    monthlyCents: vFirst.payment,
    insuranceCents: vRows.fold(0, (pSum, pRow) => pSum + pRow.insurance),
    interestCents: vRows.fold(0, (pSum, pRow) => pSum + pRow.interest),
  );
}

/// La première ligne du texte sans les numéros qui la suivent (« CIC IMMO Prêt modulable »).
String _nameOf(String pText) {
  for (final vLine in pText.split('\n')) {
    final vText = vLine.trim();
    if (vText.isNotEmpty) {
      return vText.replaceFirst(RegExp(r'(\s+\d[\d ]*)+$'), '').trim();
    }
  }

  return '';
}
