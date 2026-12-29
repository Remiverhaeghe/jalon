import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/ui/pc_waiting_card.dart';

import '../support/localized.dart';
import 'backup_pc_test.dart' show MemoryPcLink;

const _ready = PcBridge(host: '192.168.1.20', token: 'jeton-fictif');

Future<void> open(
  WidgetTester pTester, {
  PcBridge pBridge = _ready,
  required MemoryPcLink pLink,
  VoidCallback? pOnFile,
}) => pTester.pumpWidget(
  localized(
    Scaffold(
      body: PcWaitingCard(
        pcBridge: MemoryPcBridgeStore(pBridge),
        pcLink: pLink,
        onFile: pOnFile ?? () {},
      ),
    ),
  ),
);

void main() {
  testWidgets('des fichiers qui attendent se comptent, et le bouton lance le rangement', (
    pTester,
  ) async {
    var vFiled = 0;
    final vLink = MemoryPcLink()
      ..box['a.pdf'] = 'x'
      ..box['b.pdf'] = 'y';
    await open(pTester, pLink: vLink, pOnFile: () => vFiled++);
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('pc-waiting-card')), findsOneWidget);
    expect(find.text('2 fichiers attendent sur le PC'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('pc-waiting-file')));
    expect(vFiled, 1);
  });

  testWidgets('un seul fichier se dit au singulier', (pTester) async {
    await open(pTester, pLink: MemoryPcLink()..box['a.pdf'] = 'x');
    await pTester.pumpAndSettle();

    expect(find.text('1 fichier attend sur le PC'), findsOneWidget);
  });

  testWidgets('boîte vide, PC non réglé ou PC muet : rien ne s\'affiche', (pTester) async {
    await open(pTester, pLink: MemoryPcLink());
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('pc-waiting-card')), findsNothing);

    await open(pTester, pBridge: const PcBridge(), pLink: MemoryPcLink()..box['a.pdf'] = 'x');
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('pc-waiting-card')), findsNothing);

    await open(pTester, pLink: MemoryPcLink()..boxError = 'pas de réponse');
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('pc-waiting-card')), findsNothing);
  });
}
