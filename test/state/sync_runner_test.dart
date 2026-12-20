import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/backup.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/logic/secret_box.dart';
import 'package:jalon/net/pc_link.dart';
import 'package:jalon/net/sync_link.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/state/sync_runner.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/logic/declaration_checklist.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/tax_receipts.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/storage/settings_store.dart';

import '../support/fakes.dart';

class _MemorySyncLink implements SyncLink {
  _MemorySyncLink([this.held]);

  String? held;
  var stored = 0;
  bool refuse = false;

  @override
  Future<String?> fetch(PcBridge pBridge) async {
    if (refuse) {
      throw const PcLinkException('injoignable');
    }

    return held;
  }

  @override
  Future<void> store(PcBridge pBridge, String pSealed) async {
    held = pSealed;
    stored++;
  }
}

const _ready = PcBridge(host: '192.168.1.20', token: 'jeton-fictif');
const _phrase = 'phrase-de-synchro';

Future<ItemsController> _open(List<JalonItem> pItems) async {
  final vItems = ItemsController(MemoryItemStore(pItems), clock: () => fixedNow);
  await vItems.load();

  return vItems;
}

void main() {
  test('sans PC réglé, rien ne part', () async {
    final vLink = _MemorySyncLink();
    final vOutcome = await runSync(
      pLink: vLink,
      pBridgeStore: MemoryPcBridgeStore(),
      pItems: await _open([sampleSubscription()]),
      pPassphrase: _phrase,
      pIterations: 1000,
    );

    expect(vOutcome.status, SyncStatus.noBridge);
    expect(vLink.stored, 0);
  });

  test('première synchro : le PC reçoit la version chiffrée', () async {
    final vLink = _MemorySyncLink();
    final vOutcome = await runSync(
      pLink: vLink,
      pBridgeStore: MemoryPcBridgeStore(_ready),
      pItems: await _open([sampleSubscription()]),
      pPassphrase: _phrase,
      pIterations: 1000,
    );

    expect(vOutcome.status, SyncStatus.done);
    expect(vLink.stored, 1);
    expect(vLink.held, isNot(contains('Streaming test')));
    expect(importBackup((await openText(vLink.held!, _phrase))!), hasLength(1));
  });

  test(
    'la fusion ramène ce qui manque et garde le plus récent, puis le PC reçoit le tout',
    () async {
      final vRemoteItems = [
        sampleSubscription(pName: 'Nom récent').copyWith(updatedAt: DateTime.utc(2026, 12, 10)),
        sampleSubscription(pId: 'b', pName: 'Venu du web'),
      ];
      final vLink = _MemorySyncLink(
        await sealText(exportBackup(vRemoteItems, fixedNow), _phrase, pIterations: 1000),
      );
      final vLocal = await _open([
        sampleSubscription().copyWith(updatedAt: DateTime.utc(2026, 12, 1)),
      ]);

      final vOutcome = await runSync(
        pLink: vLink,
        pBridgeStore: MemoryPcBridgeStore(_ready),
        pItems: vLocal,
        pPassphrase: _phrase,
        pIterations: 1000,
      );

      expect((vOutcome.added, vOutcome.updated), (1, 1));
      expect(vLocal.allItems.map((v) => v.name).toSet(), {'Nom récent', 'Venu du web'});
      final vHeld = importBackup((await openText(vLink.held!, _phrase))!)!;
      expect(vHeld, hasLength(2));
    },
  );

  test('un mauvais mot de passe ne change rien ni ici ni sur le PC', () async {
    final vLink = _MemorySyncLink(
      await sealText(exportBackup([sampleSubscription()], fixedNow), _phrase, pIterations: 1000),
    );
    final vBefore = vLink.held;
    final vLocal = await _open([sampleSubscription(pId: 'z')]);

    final vOutcome = await runSync(
      pLink: vLink,
      pBridgeStore: MemoryPcBridgeStore(_ready),
      pItems: vLocal,
      pPassphrase: 'autre-phrase',
      pIterations: 1000,
    );

    expect(vOutcome.status, SyncStatus.wrongPassphrase);
    expect(vLink.held, vBefore);
    expect(vLocal.allItems.single.id, 'z');
  });

  test('PC injoignable : l\'échec est dit, rien n\'est perdu', () async {
    final vLink = _MemorySyncLink()..refuse = true;
    final vLocal = await _open([sampleSubscription()]);

    final vOutcome = await runSync(
      pLink: vLink,
      pBridgeStore: MemoryPcBridgeStore(_ready),
      pItems: vLocal,
      pPassphrase: _phrase,
      pIterations: 1000,
    );

    expect(vOutcome.status, SyncStatus.failed);
    expect(vOutcome.reason, 'injoignable');
    expect(vLocal.allItems, hasLength(1));
  });

  test('un élément supprimé ici est retiré du PC, et un supprimé là-bas l\'est d\'ici', () async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vLocal = await _open([
      sampleSubscription(pId: 'a'),
      sampleSubscription(pId: 'b').copyWith(updatedAt: DateTime.utc(2026, 12, 1)),
    ]);
    vLocal.onRemoved = vSettings.noteItemDeleted;
    final vRemoteItems = [
      sampleSubscription(pId: 'a'),
      sampleSubscription(pId: 'b').copyWith(updatedAt: DateTime.utc(2026, 12, 1)),
    ];
    final vPayload = jsonDecode(exportBackup(vRemoteItems, fixedNow)) as Map<String, Object?>
      ..['deleted'] = {'b': DateTime.utc(2026, 12, 5).toIso8601String()};
    final vLink = _MemorySyncLink(await sealText(jsonEncode(vPayload), _phrase, pIterations: 1000));
    await vLocal.remove('a');

    final vOutcome = await runSync(
      pLink: vLink,
      pBridgeStore: MemoryPcBridgeStore(_ready),
      pItems: vLocal,
      pSettings: vSettings,
      pPassphrase: _phrase,
      pIterations: 1000,
    );

    expect(vOutcome.removed, 1);
    expect(vLocal.allItems, isEmpty);
    final vHeld = jsonDecode((await openText(vLink.held!, _phrase))!) as Map<String, Object?>;
    expect(importBackup(jsonEncode(vHeld)), isEmpty);
    expect((vHeld['deleted']! as Map).keys.toSet(), {'a', 'b'});
    expect(vSettings.deletedItems.keys.toSet(), {'a', 'b'});
  });

  test('les papiers et réglages d\'ailleurs s\'ajoutent, et partent avec le reste', () async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
    await vPapers.load();
    await vPapers.addFolder('Local');
    final vPayload =
        jsonDecode(exportBackup([sampleSubscription()], fixedNow)) as Map<String, Object?>
          ..['papers'] = const PaperData(
            folders: [PaperFolder(id: 'lointain', name: 'Distant')],
          ).toJson()
          ..['settings'] = {'cars': <Object?>[]};
    final vLink = _MemorySyncLink(await sealText(jsonEncode(vPayload), _phrase, pIterations: 1000));

    final vOutcome = await runSync(
      pLink: vLink,
      pBridgeStore: MemoryPcBridgeStore(_ready),
      pItems: await _open([sampleSubscription()]),
      pSettings: vSettings,
      pPapers: vPapers,
      pPassphrase: _phrase,
      pIterations: 1000,
    );

    expect(vOutcome.extras, 2);
    expect(vPapers.folders.map((v) => v.name).toSet(), {'Local', 'Distant'});
    expect(vSettings.backupData.keys, contains('cars'));
    final vHeld = jsonDecode((await openText(vLink.held!, _phrase))!) as Map<String, Object?>;
    expect(vHeld.keys, containsAll(['papers', 'settings']));
  });

  test('les photos manquantes arrivent d\'ailleurs et celles d\'ici repartent', () async {
    final vStore = MemoryProofStore()..names.add('ici.jpg');
    final vItems = ItemsController(
      MemoryItemStore([sampleSubscription().copyWith(proof: 'ici.jpg')]),
      proofs: vStore,
      clock: () => fixedNow,
    );
    await vItems.load();
    final vPayload =
        jsonDecode(exportBackup([sampleSubscription()], fixedNow)) as Map<String, Object?>
          ..['proofs'] = {
            'la-bas.jpg': base64Encode([1, 2, 3]),
            'ici.jpg': base64Encode([9]),
          };
    final vLink = _MemorySyncLink(await sealText(jsonEncode(vPayload), _phrase, pIterations: 1000));

    final vOutcome = await runSync(
      pLink: vLink,
      pBridgeStore: MemoryPcBridgeStore(_ready),
      pItems: vItems,
      pPassphrase: _phrase,
      pIterations: 1000,
    );

    expect(vOutcome.photos, 1);
    expect(vStore.restored.keys, ['la-bas.jpg']);
    final vHeld = jsonDecode((await openText(vLink.held!, _phrase))!) as Map<String, Object?>;
    expect((vHeld['proofs'] as Map).keys, contains('ici.jpg'));
  });

  test(
    'deux appareils se retrouvent : logements, reçus et étapes avant de déclarer passent',
    () async {
      final vLink = _MemorySyncLink();

      // Le téléphone note ses données fictives, puis synchronise.
      final vPhone = SettingsController(MemorySettingsStore());
      await vPhone.load();
      await vPhone.setRental(
        const RentalData(
          units: [RentalUnit(id: 'v', name: 'Studio fictif')],
        ),
      );
      await vPhone.setTaxReceipts([
        TaxReceipt(
          id: 'r',
          kind: ReceiptKind.donation,
          date: DateTime(2026, 4, 2),
          cents: 5000,
          label: 'Association fictive',
        ),
      ]);
      await vPhone.setDeclarationCheck(2026, DeclarationStep.rents, pChecked: true);
      final vPhonePapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
      await vPhonePapers.load();
      await runSync(
        pLink: vLink,
        pBridgeStore: MemoryPcBridgeStore(_ready),
        pItems: await _open([sampleSubscription()]),
        pSettings: vPhone,
        pPapers: vPhonePapers,
        pPassphrase: _phrase,
        pIterations: 1000,
      );

      // Un second appareil vide reçoit tout, sans rien perdre de ses propres éléments.
      final vOther = SettingsController(MemorySettingsStore());
      await vOther.load();
      final vOtherPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
      await vOtherPapers.load();
      final vOtherItems = await _open([sampleUpkeep()]);
      await runSync(
        pLink: vLink,
        pBridgeStore: MemoryPcBridgeStore(_ready),
        pItems: vOtherItems,
        pSettings: vOther,
        pPapers: vOtherPapers,
        pPassphrase: _phrase,
        pIterations: 1000,
      );

      expect(vOther.rental.units.single.name, 'Studio fictif');
      expect(vOther.taxReceipts.single.label, 'Association fictive');
      expect(vOther.declarationChecks(2026), {DeclarationStep.rents});
      expect(vOtherItems.items.map((pItem) => pItem.id).toSet(), {
        sampleUpkeep().id,
        sampleSubscription().id,
      });
    },
  );
}
