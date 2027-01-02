import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/contract_links.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/contract_keeper_card.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<void> _open(WidgetTester pTester, {required bool pLinked}) async {
  final vItems = ItemsController(
    MemoryItemStore([
      sampleSubscription(pId: 'a', pName: 'Streaming'),
      sampleSubscription(pId: 'b', pName: 'Mobile'),
    ]),
    clock: () => fixedNow,
  );
  await vItems.load();
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();
  final vPapers = PapersController(
    MemoryPaperStore(
      PaperData(
        folders: const [PaperFolder(id: 'f', name: 'Moi')],
        papers: [
          Paper(
            id: 'p1',
            folderId: 'f',
            kind: PaperKind.subscriptionContract,
            period: DateTime(2026),
          ),
        ],
      ),
    ),
  );
  await vPapers.load();
  if (pLinked) {
    await vSettings.setRawSetting(contractLinksKey, {'a': 'p1', 'b': 'p1'});
  } else {
    await vSettings.setRawSetting(contractLinksKey, {'a': 'p1'});
  }
  await pTester.pumpWidget(
    localized(
      Scaffold(
        body: ContractKeeperCard(items: vItems, papers: vPapers, settings: vSettings),
      ),
    ),
  );
}

void main() {
  testWidgets('un contrat manque : compte, feu orange et nom de l\'abonnement', (pTester) async {
    await _open(pTester, pLinked: false);

    expect(find.text('1 / 2'), findsOneWidget);
    expect(find.byKey(const Key('contract-keeper-watch')), findsOneWidget);
    expect(find.byKey(const Key('contract-missing-b')), findsOneWidget);
    expect(find.byKey(const Key('contract-missing-a')), findsNothing);
  });

  testWidgets('tous les contrats sont gardés : feu vert, aucun nom', (pTester) async {
    await _open(pTester, pLinked: true);

    expect(find.text('2 / 2'), findsOneWidget);
    expect(find.byKey(const Key('contract-keeper-good')), findsOneWidget);
    expect(find.byKey(const Key('contract-missing-b')), findsNothing);
  });
}
