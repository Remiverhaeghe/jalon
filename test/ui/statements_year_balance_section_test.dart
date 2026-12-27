import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/ui/statements_year_balance_section.dart';

import '../support/localized.dart';

List<StatementLine> _year(int pYear, int pSpentCents) => [
  for (final vMonth in [1, 2, 3]) ...[
    StatementLine(
      date: DateTime(pYear, vMonth, 2),
      label: 'SALAIRE ENTREPRISE TEST',
      cents: 200000,
    ),
    StatementLine(
      date: DateTime(pYear, vMonth, 10),
      label: 'CARREFOUR MARKET',
      cents: -pSpentCents,
    ),
  ],
];

Widget _body(List<StatementLine> pLines) => Scaffold(
  body: Builder(
    builder: (pContext) => Column(
      children: statementsYearBalanceSection(
        pContext,
        AppLocalizations.of(pContext),
        pLines: pLines,
        pRules: const {},
      ),
    ),
  ),
);

void main() {
  testWidgets('le bilan de l\'année dit la hausse des sorties', (pTester) async {
    await pTester.pumpWidget(localized(_body([..._year(2025, 80000), ..._year(2026, 100000)])));

    expect(find.byKey(const Key('year-balance')), findsOneWidget);
    expect(find.text('Sorties en hausse de 25 % sur l\'an dernier'), findsOneWidget);
  });

  testWidgets('une baisse et une année sans comparaison', (pTester) async {
    await pTester.pumpWidget(localized(_body([..._year(2025, 100000), ..._year(2026, 80000)])));
    expect(find.text('Sorties en baisse de 20 % sur l\'an dernier'), findsOneWidget);

    await pTester.pumpWidget(localized(_body(_year(2026, 80000))));
    expect(find.byKey(const Key('year-balance')), findsOneWidget);
    expect(find.byKey(const Key('year-balance-change')), findsNothing);

    await pTester.pumpWidget(localized(_body(const [])));
    expect(find.byKey(const Key('year-balance')), findsNothing);
  });

  testWidgets('des sorties identiques donnent « stables »', (pTester) async {
    await pTester.pumpWidget(localized(_body([..._year(2025, 90000), ..._year(2026, 90000)])));

    expect(find.text('Sorties stables sur l\'an dernier'), findsOneWidget);
  });
}
