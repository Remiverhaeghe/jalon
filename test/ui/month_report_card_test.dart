import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/month_report.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/ui/month_report_card.dart';

import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('la carte montre le reste, l\'écart de dépenses, l\'épargne et les prix', (
    pTester,
  ) async {
    StatementLine line(int pMonth, String pLabel, int pCents) =>
        StatementLine(date: DateTime(2026, pMonth, 5), label: pLabel, cents: pCents);
    final vReport = monthReport([
      line(1, 'VIREMENT SALAIRE EXEMPLE', 200000),
      line(1, 'CARTE SUPERMARCHE FICTIF', -100000),
      line(2, 'VIREMENT SALAIRE EXEMPLE', 200000),
      line(2, 'CARTE SUPERMARCHE FICTIF', -120000),
    ])!;
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: SingleChildScrollView(child: MonthReportCard(report: vReport)),
        ),
      ),
    );

    expect(find.byKey(const Key('month-report')), findsOneWidget);
    expect(find.text('+20 %'), findsOneWidget);
    expect(find.byKey(const Key('month-report-left')), findsOneWidget);
    expect(find.byKey(const Key('month-report-prices')), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
  });
}
