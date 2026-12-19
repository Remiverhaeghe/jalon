import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_copro.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/rental_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<SettingsController> open(WidgetTester pTester, RentalData pData) async {
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  await vSettings.setRental(pData);
  pTester.view.physicalSize = const Size(800, 3600);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(RentalScreen(settings: vSettings, now: fixedNow, sharer: const SystemFileSharer())),
  );

  return vSettings;
}

void main() {
  const vStudio = RentalData(
    units: [RentalUnit(id: 'v', name: 'Studio fictif')],
  );

  testWidgets('un appel de fonds se saisit puis se marque payé', (pTester) async {
    final vSettings = await open(pTester, vStudio);

    await pTester.tap(find.byKey(const Key('copro-add-call-v')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('copro-label')), '1er trimestre');
    await pTester.enterText(find.byKey(const Key('copro-amount')), '450');
    await pTester.tap(find.byKey(const Key('copro-save')));
    await pTester.pumpAndSettle();

    final vCall = vSettings.rental.coproCalls.single;
    expect(vCall.amountCents, 45000);
    expect(vCall.label, '1er trimestre');

    await pTester.tap(find.byKey(Key('copro-pay-${vCall.id}')));
    await pTester.pumpAndSettle();

    expect(vSettings.rental.coproCalls.single.isPaid, isTrue);
    expect(vSettings.rental.expenses.single.kind, RentalExpenseKind.coproProvision);
    expect(find.textContaining('compté dans les charges'), findsOneWidget);
  });

  testWidgets('un montant vide n\'enregistre rien', (pTester) async {
    final vSettings = await open(pTester, vStudio);

    await pTester.tap(find.byKey(const Key('copro-add-call-v')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('copro-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.rental.coproCalls, isEmpty);
  });

  testWidgets('un appel en retard se signale et se supprime', (pTester) async {
    final vSettings = await open(
      pTester,
      vStudio.withCoproCall(
        CoproCall(id: 'a', unitId: 'v', dueOn: DateTime(2026, 10, 1), amountCents: 45000),
      ),
    );

    expect(find.textContaining('En retard depuis'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('copro-remove-a')));
    await pTester.pumpAndSettle();

    expect(vSettings.rental.coproCalls, isEmpty);
  });

  testWidgets('une assemblée se saisit avec ses décisions et annonce la prochaine', (
    pTester,
  ) async {
    final vSettings = await open(pTester, vStudio);

    await pTester.tap(find.byKey(const Key('copro-add-meeting-v')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('copro-meeting-note')), 'Toiture votée');
    await pTester.tap(find.byKey(const Key('copro-meeting-save')));
    await pTester.pumpAndSettle();

    final vMeeting = vSettings.rental.coproMeetings.single;
    expect(vMeeting.note, 'Toiture votée');
    expect(find.byKey(const Key('copro-next-v')), findsOneWidget);

    await pTester.tap(find.byKey(Key('copro-meeting-remove-${vMeeting.id}')));
    await pTester.pumpAndSettle();

    expect(vSettings.rental.coproMeetings, isEmpty);
  });
}
