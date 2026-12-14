import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/vault.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/storage/text_clipboard.dart';
import 'package:jalon/ui/vault_screen.dart';

import '../support/localized.dart';

void main() {
  testWidgets('un numéro rangé reste caché, se montre et se copie', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    final vClipboard = MemoryClipboard();
    await pTester.pumpWidget(localized(VaultScreen(settings: vSettings, clipboard: vClipboard)));

    await pTester.tap(find.byKey(const Key('vault-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('vault-label')), 'Mutuelle');
    await pTester.enterText(find.byKey(const Key('vault-value')), '987654');
    await pTester.tap(find.byKey(const Key('vault-save')));
    await pTester.pumpAndSettle();

    final vId = vSettings.vault.single.id;
    expect(find.text('••••54'), findsOneWidget);
    expect(find.text('987654'), findsNothing);

    await pTester.tap(find.byKey(Key('vault-show-$vId')));
    await pTester.pump();
    expect(find.text('987654'), findsOneWidget);

    await pTester.tap(find.byKey(Key('vault-copy-$vId')));
    await pTester.pump();
    expect(vClipboard.text, '987654');

    await pTester.tap(find.byKey(Key('vault-delete-$vId')));
    await pTester.pumpAndSettle();
    expect(vSettings.vault, isEmpty);
  });
}
