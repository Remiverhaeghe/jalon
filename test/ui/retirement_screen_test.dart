import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/state/retirement_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/retirement_screen.dart';

import '../support/localized.dart';

void main() {
  testWidgets('la saisie donne le taux de couverture, son feu et le versement', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(RetirementScreen(settings: vSettings)));

    expect(find.byKey(const Key('retirement-light')), findsNothing);

    await pTester.enterText(find.byKey(const Key('retirement-income')), '3000');
    await pTester.enterText(find.byKey(const Key('retirement-pension')), '1500');
    await pTester.enterText(find.byKey(const Key('retirement-years')), '20');
    await pTester.enterText(find.byKey(const Key('retirement-saved')), '20000');
    await pTester.tap(find.byKey(const Key('retirement-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.retirementPlan!.pensionCents, 150000);
    expect(find.byKey(const Key('retirement-light-watch')), findsOneWidget);
    expect(find.text('La pension couvre 50 % du revenu'), findsOneWidget);
    expect(find.byKey(const Key('retirement-saving')), findsOneWidget);
  });

  testWidgets('une saisie incomplète n\'enregistre rien', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(RetirementScreen(settings: vSettings)));

    await pTester.enterText(find.byKey(const Key('retirement-income')), '3000');
    await pTester.tap(find.byKey(const Key('retirement-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.retirementPlan, isNull);
  });
}
