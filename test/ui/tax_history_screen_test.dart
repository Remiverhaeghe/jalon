import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/state/tax_history_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/tax_history_screen.dart';

import '../support/localized.dart';

Future<void> _add(WidgetTester pTester, String pYear, String pIncome, String pTax) async {
  await pTester.tap(find.byKey(const Key('notice-add')));
  await pTester.pumpAndSettle();
  await pTester.enterText(find.byKey(const Key('notice-year')), pYear);
  await pTester.enterText(find.byKey(const Key('notice-income')), pIncome);
  await pTester.enterText(find.byKey(const Key('notice-tax')), pTax);
  await pTester.tap(find.byKey(const Key('notice-save')));
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('deux avis donnent l\'écart de l\'impôt, et on peut en retirer un', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(TaxHistoryScreen(settings: vSettings)));

    expect(find.byKey(const Key('notice-empty')), findsOneWidget);

    await _add(pTester, '2024', '30000', '2000');
    await _add(pTester, '2025', '32000', '2300');

    expect(vSettings.taxNotices.length, 2);
    expect(find.textContaining('+300,00'), findsWidgets);

    await pTester.tap(find.byKey(const Key('notice-delete-2025')));
    await pTester.pumpAndSettle();
    expect(vSettings.taxNotices.single.year, 2024);
  });

  testWidgets('une année absurde n\'enregistre rien', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(TaxHistoryScreen(settings: vSettings)));

    await _add(pTester, '12', '30000', '2000');

    expect(vSettings.taxNotices, isEmpty);
  });
}
