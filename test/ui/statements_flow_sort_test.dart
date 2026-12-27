import 'package:flutter/material.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/cash_flow.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_sorting.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/statements_flow_section.dart';
import 'package:jalon/ui/statements_sort_section.dart';

import '../support/localized.dart';

void main() {
  final vMonths = [
    for (var vMonth = 9; vMonth <= 11; vMonth++)
      CashFlowMonth(
        month: DateTime(2026, vMonth),
        incomeCents: 200000,
        spentCents: 100000 + vMonth * 1000,
        savedCents: 20000,
      ),
  ];

  testWidgets('les barres montrent le dernier mois, un toucher change le détail', (pTester) async {
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: Builder(
            builder: (pContext) => ListView(
              children: statementsFlowSection(
                pContext,
                AppLocalizations.of(pContext),
                pMonths: vMonths,
              ),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('cash-flow-title')), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const Key('cash-flow-detail')),
        matching: find.text('novembre 2026'),
      ),
      findsOneWidget,
    );

    await pTester.tap(find.byKey(const Key('cash-flow-month-0')));
    await pTester.pump();

    expect(
      find.descendant(
        of: find.byKey(const Key('cash-flow-detail')),
        matching: find.text('septembre 2026'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('moins de deux mois : rien', (pTester) async {
    await pTester.pumpWidget(
      localized(
        Builder(
          builder: (pContext) => Column(
            children: statementsFlowSection(
              pContext,
              AppLocalizations.of(pContext),
              pMonths: vMonths.take(1).toList(),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('cash-flow-title')), findsNothing);
  });

  testWidgets('un choix « virement interne » est gardé pour le commerçant', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    var vChanged = 0;
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: Builder(
            builder: (pContext) => ListView(
              children: statementsSortSection(
                pContext,
                AppLocalizations.of(pContext),
                pCandidates: const [
                  SortCandidate(
                    key: 'compte fictif',
                    label: 'VIR COMPTE B FICTIF',
                    totalCents: 80000,
                    count: 1,
                  ),
                ],
                pSettings: vSettings,
                pOnChanged: () => vChanged++,
              ),
            ),
          ),
        ),
      ),
    );

    await pTester.tap(find.byKey(const Key('sort-compte fictif-transfer')));
    await pTester.pump();

    expect(vSettings.statementRules['compte fictif'], StatementCategory.transfer);
    expect(vChanged, 1);
  });
}
