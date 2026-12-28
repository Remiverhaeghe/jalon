import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/money.dart';
import 'package:jalon/logic/shared_payload.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/storage/share_inbox.dart';
import 'package:jalon/ui/share_listener.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

class FakeInbox implements ShareInbox {
  FakeInbox(this.waiting);

  SharedPayload? waiting;

  @override
  Future<SharedPayload?> take() async {
    final vOne = waiting;
    waiting = null;

    return vOne;
  }
}

Future<void> open(
  WidgetTester pTester,
  FakeInbox pInbox,
  SharedTextReader pReader, {
  SettingsController? pSettings,
}) async {
  final vItems = ItemsController(MemoryItemStore([]), clock: () => fixedNow);
  await vItems.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(
      ShareListener(
        inbox: pInbox,
        items: vItems,
        reader: pReader,
        settings: pSettings,
        child: const Scaffold(body: Text('accueil')),
      ),
    ),
  );
  await pTester.pumpAndSettle();
}

void main() {
  testWidgets('un texte partagé ouvre le formulaire prérempli après le choix de la famille', (
    pTester,
  ) async {
    final vInbox = FakeInbox(const SharedPayload(kind: SharedKind.text, text: 'x'));
    await open(
      pTester,
      vInbox,
      (_) async => 'Plomberie Exemple\nFacture\nDate : 14/11/2026\nTotal TTC 149,90 €',
    );

    await pTester.tap(find.byKey(const Key('share-family-subscription')));
    await pTester.pumpAndSettle();

    expect(find.text('149,90'), findsOneWidget);
    expect(find.text('Plomberie Exemple'), findsOneWidget);
  });

  testWidgets('un partage illisible le dit sans ouvrir de formulaire', (pTester) async {
    final vInbox = FakeInbox(const SharedPayload(kind: SharedKind.pdf, path: '/x.pdf'));
    await open(pTester, vInbox, (_) async => null);

    expect(find.textContaining('Rien de lisible'), findsOneWidget);
    expect(find.byKey(const Key('share-family-subscription')), findsNothing);
  });

  testWidgets('sans partage en attente, l\'accueil reste seul', (pTester) async {
    await open(pTester, FakeInbox(null), (_) async => 'x');

    expect(find.text('accueil'), findsOneWidget);
    expect(find.byKey(const Key('share-family-subscription')), findsNothing);
  });

  testWidgets('renoncer au choix de la famille n\'ouvre rien', (pTester) async {
    final vInbox = FakeInbox(const SharedPayload(kind: SharedKind.text, text: 'x'));
    await open(pTester, vInbox, (_) async => 'Facture 10,00 €');

    await pTester.tapAt(const Offset(10, 10));
    await pTester.pumpAndSettle();

    expect(find.text('accueil'), findsOneWidget);
  });

  testWidgets('le raccourci d\'ajout demande la famille puis ouvre un formulaire vide', (
    pTester,
  ) async {
    final vInbox = FakeInbox(const SharedPayload(kind: SharedKind.add));
    await open(pTester, vInbox, (_) async => fail('rien à lire pour un ajout'));

    await pTester.tap(find.byKey(const Key('share-family-subscription')));
    await pTester.pumpAndSettle();

    expect(find.text('Plomberie Exemple'), findsNothing);
    expect(find.byType(TextField), findsWidgets);
  });

  testWidgets('la tuile des réglages rapides masque puis montre les montants', (pTester) async {
    addTearDown(() => hideAmounts = false);
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await open(
      pTester,
      FakeInbox(const SharedPayload(kind: SharedKind.hide, hidden: true)),
      (_) async => fail('rien à lire pour un masquage'),
      pSettings: vSettings,
    );

    expect(vSettings.amountsHidden, isTrue);
    expect(find.byKey(const Key('share-family-subscription')), findsNothing);
  });
}
