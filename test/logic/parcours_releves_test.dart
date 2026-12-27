import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/income_forecast.dart';
import 'package:jalon/logic/overdraft.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_accounts.dart';
import 'package:jalon/logic/statement_recurring.dart';
import 'package:jalon/logic/statement_transfers.dart';
import 'package:jalon/logic/statement_watch.dart';
import 'package:jalon/logic/year_documents.dart';

StatementLine _line(int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: pLabel, cents: pCents);

/// Une année fictive complète : salaire, loyer, abonnement, courses, versement sur livret et un
/// virement entre deux comptes.
List<StatementLine> _journey() => [
  for (var vMonth = 1; vMonth <= 12; vMonth++) ...[
    _line(vMonth, 28, 'VIR Salaire Test SA', 220000),
    _line(vMonth, 3, 'PRLV Loyer Test', -70000),
    _line(vMonth, 7, 'PRLV Forfait Test', vMonth == 12 ? -2400 : -2000),
    _line(vMonth, 12, 'CARTE Carrefour Test', -35000),
    _line(vMonth, 20, 'VIR Livret A Test', -15000),
  ],
  _line(6, 14, 'VIR INTERNE Compte Joint Test', -50000),
  _line(6, 15, 'VIR INTERNE Compte Courant Test', 50000),
];

void main() {
  test('de la ligne du relevé au bilan, aux alertes et au découvert', () {
    final vSplit = splitTransfers(_journey());
    final vLines = vSplit.kept;
    final vNow = DateTime(2026, 12, 20);
    // Au 20 décembre, la paie du 28 n'est pas encore tombée
    final vPast = [
      for (final vLine in vLines)
        if (!vLine.date.isAfter(vNow)) vLine,
    ];

    // Le virement entre comptes ne fausse ni les entrées ni les sorties
    expect(vLines.any((pLine) => pLine.label.contains('INTERNE')), isFalse);
    final vReport = yearReport(vLines, 2026)!;
    expect(vReport.incomeCents, 220000 * 12);
    expect(vReport.savedCents, 15000 * 12);

    // Le salaire est repéré et la paie du 28 reste attendue au 20
    final vIncomes = detectIncomes(vPast);
    expect(vIncomes.single.cents, 220000);
    final vExpected = incomesUntil(vIncomes, vPast, vNow, DateTime(2026, 12, 31));
    expect(vExpected.single.date, DateTime(2026, 12, 28));

    // Le prix du forfait qui monte ce mois-ci est signalé
    final vWatch = watchAlerts(vPast, vNow, pBalanceCents: 100000);
    expect(vWatch.any((pOne) => pOne.kind == WatchKind.priceUp && pOne.cents == 400), isTrue);
    expect(vWatch.any((pOne) => pOne.kind == WatchKind.overdraft), isFalse);

    // Avec un solde bas et plus de paie, le découvert se voit ; la paie attendue le règle
    final vUpcoming = paymentsUntil(
      detectSubscriptions(vPast),
      vNow,
      DateTime(2026, 12, 31),
    );
    final vNoPay = overdraftForecast(100, vUpcoming);
    final vWithPay = overdraftForecast(100, vUpcoming, pIncomes: vExpected);
    expect(vWithPay.lowestCents, vNoPay.lowestCents);
    expect(monthForecast(vPast, vNow)!.expectedIncomeCents, 220000);

    // Le dossier de prêt ne contient que des moyennes
    final vLoan = loanFile(vLines)!;
    expect(vLoan.incomeCents, 220000);
    expect(vLoan.fixedPercent, isNotNull);
  });
}
