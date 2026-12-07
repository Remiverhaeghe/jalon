import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/backup.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/text_clipboard.dart';
import 'package:jalon/ui/backup_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

Future<ItemsController> open(
  WidgetTester pTester,
  MemoryClipboard pClipboard, {
  FileSharer? pSharer,
}) async {
  final vItems = ItemsController(MemoryItemStore([sampleSubscription()]), clock: () => fixedNow);
  await vItems.load();
  await pTester.pumpWidget(localized(BackupScreen(
        items: vItems,
        clipboard: pClipboard,
        sharer: pSharer ?? MemoryFileSharer(),
      )));

  return vItems;
}

void main() {
  testWidgets('copier met la sauvegarde dans le presse-papiers et le dit', (pTester) async {
    final vClipboard = MemoryClipboard();
    await open(pTester, vClipboard);

    await pTester.tap(find.text('Copier la sauvegarde'));
    await pTester.pumpAndSettle();

    expect(importBackup(vClipboard.text!)!.single.id, 'a');
    expect(find.text('Sauvegarde copiée : 1 élément'), findsOneWidget);
  });

  testWidgets('restaurer refuse un presse-papiers qui n\'est pas une sauvegarde', (pTester) async {
    final vItems = await open(pTester, MemoryClipboard('autre chose'));

    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();

    expect(find.text('Le presse-papiers ne contient pas de sauvegarde Jalon.'), findsOneWidget);
    expect(vItems.items, hasLength(1));
  });

  testWidgets('restaurer refuse un presse-papiers vide', (pTester) async {
    await open(pTester, MemoryClipboard());

    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();

    expect(find.text('Le presse-papiers ne contient pas de sauvegarde Jalon.'), findsOneWidget);
  });

  testWidgets('restaurer demande confirmation puis remplace les données', (pTester) async {
    final vClipboard = MemoryClipboard(exportBackup([sampleWarranty(), sampleUpkeep()], fixedNow));
    final vItems = await open(pTester, vClipboard);

    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();
    expect(find.text('Remplacer les données ?'), findsOneWidget);
    await pTester.tap(find.widgetWithText(FilledButton, 'Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();

    expect(vItems.items.map((pItem) => pItem.id), ['w', 'u']);
    expect(find.text('Restauré : 2 éléments'), findsOneWidget);
  });

  testWidgets('copier en CSV met le tableur dans le presse-papiers', (pTester) async {
    final vClipboard = MemoryClipboard();
    await open(pTester, vClipboard);

    await pTester.tap(find.text('Copier en tableur (CSV)'));
    await pTester.pump();

    expect(vClipboard.text, startsWith('famille;nom;'));
    expect(find.text('Tableur copié : 1 élément'), findsOneWidget);
  });

  testWidgets('annuler la restauration garde les données', (pTester) async {
    final vClipboard = MemoryClipboard(exportBackup([sampleWarranty()], fixedNow));
    final vItems = await open(pTester, vClipboard);

    await pTester.tap(find.text('Restaurer depuis le presse-papiers'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.text('Annuler'));
    await pTester.pumpAndSettle();

    expect(vItems.items.single.id, 'a');
  });

  test('le presse-papiers en mémoire garde ce qu\'on y écrit', () async {
    final vClipboard = MemoryClipboard();

    await vClipboard.write('texte');

    expect(await vClipboard.read(), 'texte');
  });

  testWidgets('l\'agenda part en fichier .ics avec les échéances en français', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, MemoryClipboard(), pSharer: vSharer);

    await pTester.tap(find.text('Envoyer vers l\'agenda (.ics)'));
    await pTester.pumpAndSettle();

    final vFile = vSharer.shared.single;
    expect(vFile.name, 'jalon.ics');
    expect(vFile.mime, 'text/calendar');
    expect(vFile.content, contains('SUMMARY:Streaming test : renouvellement'));
    expect(vFile.content, contains('DTSTART;VALUE=DATE:20261220'));
  });
}
