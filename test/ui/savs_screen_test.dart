import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/people.dart';
import 'package:jalon/logic/savs_form.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/savs_screen.dart';

import '../support/localized.dart';

void main() {
  testWidgets('remplir une rubrique depuis une fiche puis la retrouver', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.setPerson(
      const Person(
        id: 'p1',
        role: PersonRole.concerned,
        lastName: 'Exemple',
        firstName: 'Camille',
        mobile: '06 00 00 00 00',
      ),
    );
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(SavsScreen(settings: vSettings)));

    await pTester.tap(find.byKey(const Key('savs-section-person')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('savs-fill')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('savs-fill-p1')));
    await pTester.pumpAndSettle();

    expect(find.widgetWithText(TextField, 'EXEMPLE'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('savs-person.civility-Monsieur')));
    await pTester.pump();
    pTester.state<NavigatorState>(find.byType(Navigator)).pop();
    await pTester.pumpAndSettle();

    expect(vSettings.savsAnswers['person.last'], 'EXEMPLE');
    expect(vSettings.savsAnswers['person.mobile'], '06 00 00 00 00');
    expect(vSettings.savsAnswers['person.civility'], 'Monsieur');
  });

  testWidgets('le PDF à remplir se partage', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    final vSharer = MemoryFileSharer();
    await pTester.pumpWidget(localized(SavsScreen(settings: vSettings, sharer: vSharer)));

    await pTester.runAsync(() async {
      await pTester.tap(find.byKey(const Key('savs-pdf')));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });

    expect(vSharer.sharedBytes.single.name, 'dossier-savs-samsah.pdf');
    expect(vSharer.sharedBytes.single.mime, 'application/pdf');
  });

  testWidgets('la préparation MDPH garde ses réponses à part et partage son propre PDF', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    final vSharer = MemoryFileSharer();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(SavsScreen(settings: vSettings, sharer: vSharer, spec: mdphSpec)),
    );

    await pTester.tap(find.byKey(const Key('savs-section-request')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('savs-request.kind-Renouvellement')));
    await pTester.pump();
    pTester.state<NavigatorState>(find.byType(Navigator)).pop();
    await pTester.pumpAndSettle();

    expect(vSettings.formAnswers('mdph')['request.kind'], 'Renouvellement');
    expect(vSettings.savsAnswers, isEmpty);

    await pTester.runAsync(() async {
      await pTester.tap(find.byKey(const Key('savs-pdf')));
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    expect(vSharer.sharedBytes.single.name, 'preparation-dossier-mdph.pdf');
  });
}
