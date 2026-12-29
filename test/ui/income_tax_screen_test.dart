import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/money.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/income_tax_screen.dart';

import '../support/localized.dart';

void main() {
  testWidgets('la saisie donne l\'impôt estimé, une saisie vide ne donne rien', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(IncomeTaxScreen(settings: vSettings)));

    await pTester.tap(find.byKey(const Key('tax-run')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('tax-result')), findsNothing);

    await pTester.enterText(find.byKey(const Key('tax-income')), '40000');
    await pTester.enterText(find.byKey(const Key('tax-parts')), '1');
    await pTester.tap(find.byKey(const Key('tax-run')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('tax-result')), findsOneWidget);
    expect(find.textContaining(formatMoney(510399)), findsOneWidget);
    expect(find.text('30 %'), findsOneWidget);
  });

  testWidgets('un versement sur un PER donne l\'impôt économisé', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(IncomeTaxScreen(settings: vSettings)));
    await pTester.enterText(find.byKey(const Key('tax-income')), '40000');
    await pTester.enterText(find.byKey(const Key('tax-parts')), '1');
    await pTester.tap(find.byKey(const Key('tax-run')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('tax-per-saved')), findsNothing);

    await pTester.enterText(find.byKey(const Key('tax-per')), '1000');
    await pTester.tap(find.byKey(const Key('tax-run')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('tax-per-saved')), findsOneWidget);
    expect(find.textContaining('Impôt économisé par le PER'), findsOneWidget);
  });
}
