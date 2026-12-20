import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/budget_alert.dart';
import 'package:jalon/logic/statement_categories.dart';
import 'package:jalon/logic/statement_review.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/budget_alert_card.dart';

import '../support/localized.dart';

void main() {
  testWidgets('la carte dit les plafonds dépassés ou presque atteints, et se tait sans alerte', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(BudgetAlertCard(settings: vSettings)));

    expect(find.byKey(const Key('home-budget-alert')), findsNothing);

    await vSettings.setBudgetAlerts(
      budgetAlertsOf([
        const BudgetStatus(
          category: StatementCategory.groceries,
          spentCents: 12000,
          limitCents: 10000,
        ),
        const BudgetStatus(category: StatementCategory.fees, spentCents: 9000, limitCents: 10000),
      ], DateTime(2026, 11)),
    );
    await pTester.pumpWidget(localized(BudgetAlertCard(settings: vSettings)));

    expect(find.byKey(const Key('home-budget-alert')), findsOneWidget);
    expect(find.textContaining('plafond de'), findsOneWidget);
    expect(find.textContaining('presque atteint'), findsOneWidget);
  });
}
