import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';
import 'package:jalon/logic/cash_flow.dart';
import 'package:jalon/ui/statements_strip_section.dart';

import '../support/localized.dart';

CashFlowMonth _month(int pMonth, int pSpent) => CashFlowMonth(
  month: DateTime(2026, pMonth),
  incomeCents: 200000,
  spentCents: pSpent,
  savedCents: 0,
);

Widget _body(List<CashFlowMonth> pMonths) => Scaffold(
  body: Builder(
    builder: (pContext) => Column(
      children: statementsStripSection(pContext, AppLocalizations.of(pContext), pMonths: pMonths),
    ),
  ),
);

void main() {
  testWidgets('une pastille par mois, rouge quand les sorties dépassent les entrées', (
    pTester,
  ) async {
    await pTester.pumpWidget(localized(_body([_month(1, 100000), _month(2, 250000)])));

    expect(find.byKey(const Key('months-strip')), findsOneWidget);
    expect(find.byKey(const Key('strip-2026-1')), findsOneWidget);
    final vBad = pTester.widget<Icon>(find.byKey(const Key('strip-2026-2')));
    final vGood = pTester.widget<Icon>(find.byKey(const Key('strip-2026-1')));
    expect(vBad.color, isNot(vGood.color));
  });

  testWidgets('un seul mois : pas de frise', (pTester) async {
    await pTester.pumpWidget(localized(_body([_month(1, 100000)])));

    expect(find.byKey(const Key('months-strip')), findsNothing);
  });
}
