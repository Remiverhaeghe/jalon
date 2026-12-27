import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_recurring.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/statements_trend_sections.dart';

import '../support/localized.dart';

StatementLine _line(int pMonth, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, 5), label: pLabel, cents: pCents);

DetectedSubscription _payment(String pKey, int pCents, {int? pBefore}) => DetectedSubscription(
  key: pKey,
  label: pKey,
  cents: pCents,
  period: BillingPeriod.monthly,
  count: 5,
  last: DateTime(2026, 11, 5),
  next: DateTime(2026, 12, 5),
  category: StatementCategory.bills,
  previousCents: pBefore,
);

void main() {
  testWidgets('face à la moyenne : une ligne par famille avec sa flèche', (pTester) async {
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: Builder(
            builder: (pContext) => ListView(
              children: statementsFamilyTrendSection(
                pContext,
                AppLocalizations.of(pContext),
                pLines: [
                  _line(9, 'Carrefour', -40000),
                  _line(10, 'Carrefour', -60000),
                  _line(11, 'Carrefour', -75000),
                ],
                pRules: const {},
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('trend-title')), findsOneWidget);
    expect(find.byKey(const Key('trend-groceries')), findsOneWidget);
    expect(find.textContaining('↑ +50 %'), findsOneWidget);
  });

  testWidgets('découvert : saisie du solde puis alerte et virement conseillé', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: statementsOverdraftSection(
            pSettings: vSettings,
            pMonthOpen: true,
            pUpcoming: [_payment('loyer', 50000)],
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('overdraft-open')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('overdraft-open')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('overdraft-field')), '300,00');
    await pTester.tap(find.byKey(const Key('overdraft-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.accountBalanceCents, 30000);
    expect(find.byKey(const Key('overdraft-body')), findsOneWidget);
    expect(find.textContaining('Découvert prévu'), findsOneWidget);
  });

  testWidgets('découvert : la courbe du solde descend au paiement et vire au rouge', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setAccountBalance(30000);
    final vToday = DateTime(2026, 12, 20);
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: statementsOverdraftSection(
            pSettings: vSettings,
            pMonthOpen: true,
            pUpcoming: [_payment('loyer', 50000)],
            pNow: vToday,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('balance-curve')), findsOneWidget);
    expect(find.byKey(const Key('balance-day-20')), findsOneWidget);
    expect(find.byKey(const Key('balance-day-31')), findsOneWidget);
  });

  testWidgets('découvert : rien sans réglages ou hors du mois en cours', (pTester) async {
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: Column(
            children: [
              statementsOverdraftSection(pSettings: null, pMonthOpen: true, pUpcoming: const []),
              statementsOverdraftSection(
                pSettings: SettingsController(MemorySettingsStore()),
                pMonthOpen: false,
                pUpcoming: const [],
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('overdraft-open')), findsNothing);
  });

  testWidgets('coût annuel : total, nombre et prix en hausse', (pTester) async {
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: Builder(
            builder: (pContext) => ListView(
              children: statementsYearlySection(
                pContext,
                AppLocalizations.of(pContext),
                pFound: [_payment('streaming', 1500, pBefore: 1000), _payment('assurance', 3000)],
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('yearly-body')), findsOneWidget);
    expect(find.text('↑ streaming'), findsOneWidget);
    expect(find.text('assurance'), findsOneWidget);
  });
}
