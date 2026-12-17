/// Export pour le comptable : les recettes et les dépenses de chaque logement sur une année, en
/// lignes datées, prêtes pour un tableur (CSV) ou un dossier PDF avec les factures jointes.
library;

import 'csv.dart';
import 'item.dart';
import 'rental.dart';

/// Mots de l'export, pris dans les textes de l'appli par l'écran.
class AccountingWords {
  const AccountingWords({
    required this.income,
    required this.expense,
    required this.rent,
    required this.charges,
    required this.yearRent,
    required this.kindName,
    required this.monthName,
  });

  /// « recette » et « dépense », pour la colonne du sens.
  final String income;
  final String expense;

  /// Nature d'un loyer et de ses provisions pour charges.
  final String rent;
  final String charges;

  /// Libellé d'un loyer saisi pour l'année entière (« Loyers de 2026 »).
  final String Function(int pYear) yearRent;

  /// Nom d'une nature de dépense.
  final String Function(RentalExpenseKind pKind) kindName;

  /// Libellé du loyer d'un mois (« Loyer de mars 2026 »).
  final String Function(DateTime pMonth) monthName;
}

/// Une ligne de l'export : une recette (montant positif) ou une dépense (montant négatif).
class AccountingRow {
  const AccountingRow({
    required this.date,
    required this.unitId,
    required this.unit,
    required this.income,
    required this.nature,
    required this.label,
    required this.cents,
    this.proof,
  });

  final DateTime date;
  final String unitId;
  final String unit;
  final bool income;
  final String nature;
  final String label;

  /// Montant signé : positif pour une recette, négatif pour une dépense.
  final int cents;

  /// Nom de la facture jointe, chiffrée sur le téléphone.
  final String? proof;
}

/// Lignes de l'année [pYear], logement par logement puis par date. Les loyers reçus mois par mois
/// donnent une ligne par mois (et une pour les provisions sur charges) ; sans eux, le loyer saisi
/// pour l'année donne une ligne au 31 décembre.
List<AccountingRow> accountingRows(RentalData pData, int pYear, AccountingWords pWords) {
  final rRows = <AccountingRow>[];
  for (final vUnit in pData.units) {
    final vUnitRows = <AccountingRow>[];
    final vPayments = [
      for (final vPayment in pData.payments)
        if (vPayment.unitId == vUnit.id && vPayment.month.year == pYear) vPayment,
    ];
    if (vPayments.isEmpty) {
      final vRent = pData.rentOf(vUnit.id, pYear);
      if (vRent > 0) {
        vUnitRows.add(
          AccountingRow(
            date: DateTime(pYear, 12, 31),
            unitId: vUnit.id,
            unit: vUnit.name,
            income: true,
            nature: pWords.rent,
            label: pWords.yearRent(pYear),
            cents: vRent,
          ),
        );
      }
    }
    for (final vPayment in vPayments) {
      vUnitRows.add(
        AccountingRow(
          date: vPayment.receivedOn,
          unitId: vUnit.id,
          unit: vUnit.name,
          income: true,
          nature: pWords.rent,
          label: pWords.monthName(vPayment.month),
          cents: vPayment.rentCents,
        ),
      );
      if (vPayment.chargesCents != 0) {
        vUnitRows.add(
          AccountingRow(
            date: vPayment.receivedOn,
            unitId: vUnit.id,
            unit: vUnit.name,
            income: true,
            nature: pWords.charges,
            label: pWords.monthName(vPayment.month),
            cents: vPayment.chargesCents,
          ),
        );
      }
    }
    for (final vExpense in pData.expenses) {
      if (vExpense.unitId != vUnit.id || vExpense.paidOn.year != pYear) {
        continue;
      }
      vUnitRows.add(
        AccountingRow(
          date: vExpense.paidOn,
          unitId: vUnit.id,
          unit: vUnit.name,
          income: false,
          nature: pWords.kindName(vExpense.kind),
          label: vExpense.label,
          cents: -vExpense.amountCents,
          proof: vExpense.proof,
        ),
      );
    }
    vUnitRows.sort((pA, pB) => pA.date.compareTo(pB.date));
    rRows.addAll(vUnitRows);
  }

  return rRows;
}

/// Totaux d'un logement : recettes, dépenses (positives) et solde.
({int income, int expense, int balance}) accountingTotals(Iterable<AccountingRow> pRows) {
  var vIncome = 0;
  var vExpense = 0;
  for (final vRow in pRows) {
    if (vRow.income) {
      vIncome += vRow.cents;
    } else {
      vExpense -= vRow.cents;
    }
  }

  return (income: vIncome, expense: vExpense, balance: vIncome - vExpense);
}

/// Montant écrit pour le comptable, à la virgule et sans espace : « 1250,00 », « -38,40 ».
String accountingAmount(int pCents) {
  final vAbs = pCents.abs();

  return '${pCents < 0 ? '-' : ''}${vAbs ~/ 100},${(vAbs % 100).toString().padLeft(2, '0')}';
}

/// Nom de la facture d'une ligne dans le dossier : date, logement et numéro de ligne, pour que le
/// comptable la retrouve depuis le tableau (« 2026-03-14 Studio 3.jpg »).
String invoiceName(AccountingRow pRow, int pNumber) {
  final vExtension = (pRow.proof ?? '').contains('.')
      ? pRow.proof!.substring(pRow.proof!.lastIndexOf('.'))
      : '';
  final vUnit = pRow.unit.replaceAll(RegExp(r'[\\/:*?"<>|]'), ' ').trim();

  return '${dateToJson(pRow.date)} $vUnit $pNumber$vExtension';
}

/// Export en CSV (point-virgule, montants à la virgule) : date, logement, sens, nature, libellé,
/// montant et nom de la facture jointe dans le dossier.
String accountingCsv(List<AccountingRow> pRows, AccountingWords pWords) {
  final rLines = <String>['date;logement;sens;nature;libelle;montant;facture'];
  for (final (vIndex, vRow) in pRows.indexed) {
    rLines.add(
      [
        dateToJson(vRow.date),
        csvCell(vRow.unit),
        vRow.income ? pWords.income : pWords.expense,
        csvCell(vRow.nature),
        csvCell(vRow.label),
        accountingAmount(vRow.cents),
        if (vRow.proof == null) '' else csvCell(invoiceName(vRow, vIndex + 1)),
      ].join(';'),
    );
  }

  return '${rLines.join('\n')}\n';
}
