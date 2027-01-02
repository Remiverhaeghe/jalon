/// Résumé d'une année pour la déclaration : ce qui a été gardé, le net perçu sur les bulletins,
/// les chèques énergie reçus et l'état de contrôle des factures.
library;

import 'energy_cheque.dart';
import 'papers.dart';
import 'payslips.dart';

/// Les chiffres d'une année.
class YearSummary {
  const YearSummary({
    required this.year,
    required this.paperCount,
    required this.payslipCount,
    required this.netCents,
    required this.chequeCents,
    required this.billCount,
    required this.billsToCheck,
  });

  final int year;
  final int paperCount;
  final int payslipCount;
  final int netCents;
  final int chequeCents;
  final int billCount;
  final int billsToCheck;
}

const _billKinds = {
  PaperKind.energyBill,
  PaperKind.phoneBill,
  PaperKind.insuranceCertificate,
  PaperKind.carInsurance,
};

/// Résume l'année [pYear] : papiers dont la période tombe dans l'année, bulletins de l'année et
/// factures contrôlées. Les montants absents comptent pour zéro.
YearSummary summarizeYear({
  required int pYear,
  required List<Paper> pPapers,
  required List<PayslipFacts> pPayslips,
  required ChequeBook pBook,
}) {
  final vPapers = pPapers.where((pOne) => pOne.period.year == pYear).toList();
  final vSlips = pPayslips.where((pOne) => pOne.period.year == pYear).toList();
  final vCheques = vPapers
      .where((pOne) => pOne.kind == PaperKind.energyCheque)
      .fold<int>(0, (pSum, pOne) => pSum + (pBook.amounts[pOne.id] ?? 0));
  final vBills = vPapers.where((pOne) => _billKinds.contains(pOne.kind)).toList();

  return YearSummary(
    year: pYear,
    paperCount: vPapers.length,
    payslipCount: vSlips.length,
    netCents: vSlips.fold<int>(0, (pSum, pOne) => pSum + (pOne.netCents ?? 0)),
    chequeCents: vCheques,
    billCount: vBills.length,
    billsToCheck: vBills.where((pOne) => pBook.checks[pOne.id] == false).length,
  );
}
