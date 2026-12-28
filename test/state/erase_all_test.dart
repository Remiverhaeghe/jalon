import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/consultation_mode.dart';
import 'package:jalon/state/erase_all.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/proof_store.dart';
import 'package:jalon/storage/settings_store.dart';

import '../support/fakes.dart';

void main() {
  tearDown(() => ConsultationMode.active = false);

  test('tout ce qui a été saisi part, le verrou et l\'affichage restent', () async {
    final vProofs = MemoryProofStore(next: 'p1.jpg');
    final vItems = ItemsController(
      MemoryItemStore([sampleSubscription(), sampleWarranty()]),
      proofs: vProofs,
      clock: () => fixedNow,
    );
    await vItems.load();
    final vPapers = PapersController(MemoryPaperStore(), proofs: vProofs, clock: () => fixedNow);
    final vFolder = await vPapers.addFolder('Dossier test');
    await vPapers.addPaper(
      vFolder.id,
      PaperKind.taxNotice,
      DateTime(2026),
      pSource: ProofSource.camera,
    );
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRawSetting('taxIncome', 3480000);
    await vSettings.setRawSetting('holdings', [1, 2]);
    await vSettings.setRawSetting('theme', 'dark');
    await vSettings.setRawSetting('language', 'en');

    await eraseAllData(items: vItems, papers: vPapers, settings: vSettings);

    expect(vItems.allItems, isEmpty);
    expect(vPapers.data.folders, isEmpty);
    expect(vPapers.data.papers, isEmpty);
    expect(vSettings.rawSetting('taxIncome'), isNull);
    expect(vSettings.rawSetting('holdings'), isNull);
    expect(vSettings.rawSetting('theme'), 'dark');
    expect(vSettings.rawSetting('language'), 'en');
    expect(vProofs.removed, contains('p1.jpg'));
  });

  test('sans papiers, seuls les éléments et les réglages partent', () async {
    final vItems = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
    await vItems.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRawSetting('taxRate', 7.5);

    await eraseAllData(items: vItems, settings: vSettings);

    expect(vItems.allItems, isEmpty);
    expect(vSettings.rawSetting('taxRate'), isNull);
  });

  test('en mode consultation, rien n\'est effacé', () async {
    final vItems = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
    await vItems.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setRawSetting('taxRate', 7.5);

    ConsultationMode.active = true;
    await eraseAllData(items: vItems, settings: vSettings);

    expect(vItems.allItems, hasLength(1));
    expect(vSettings.rawSetting('taxRate'), 7.5);
  });

  test('le dossier des pièces jointes est vidé, sous-dossiers compris', () async {
    final vFolder = Directory.systemTemp.createTempSync('jalon_proofs');
    addTearDown(() => vFolder.deleteSync(recursive: true));
    File('${vFolder.path}/a.jpg').writeAsStringSync('x');
    Directory('${vFolder.path}/sous').createSync();
    File('${vFolder.path}/sous/b.jpg').writeAsStringSync('x');

    await FileProofStore(vFolder).removeAll();

    expect(vFolder.listSync(), isEmpty);
  });

  test('un dossier de pièces absent ne gêne pas', () async {
    final vFolder = Directory('${Directory.systemTemp.path}/jalon_absent_${fixedNow.microsecond}');

    await FileProofStore(vFolder).removeAll();

    expect(vFolder.existsSync(), isFalse);
  });
}
