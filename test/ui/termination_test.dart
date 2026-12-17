import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/l10n/gen/app_localizations_fr.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/text_clipboard.dart';
import 'package:jalon/ui/termination_screen.dart';
import 'package:jalon/ui/termination_text.dart';

import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  final vTexts = AppLocalizationsFr();
  final vToday = DateTime(2026, 12, 14);

  TerminationText build({bool pMail = false, DateTime? pEffective, String pName = ''}) =>
      buildTermination(
        vTexts,
        pLanguage: 'fr',
        pService: 'Streaming test',
        pToday: vToday,
        pAsMail: pMail,
        pName: pName,
        pAddress: '1 rue Test',
        pRef: 'AB123',
        pCity: 'Lille',
        pEffective: pEffective,
      );

  test('la lettre porte le lieu, la date, la référence et la demande', () {
    final vText = build(pName: 'Camille Test', pEffective: DateTime(2027, 1, 20)).body;

    expect(vText, startsWith('Camille Test\n1 rue Test\n\nFait à Lille, le 14 décembre 2026'));
    expect(vText, contains('« Streaming test »'));
    expect(vText, contains('Référence : AB123'));
    expect(vText, contains('prenne effet le 20 janvier 2027'));
    expect(vText, endsWith('Camille Test'));
  });

  test('sans date, la résiliation vise la première date possible', () {
    expect(build().body, contains('première date possible'));
  });

  test('le mail a un objet et pas d\'en-tête de lettre', () {
    final vText = build(pMail: true, pName: 'Camille Test');

    expect(vText.subject, 'Résiliation de mon contrat Streaming test');
    expect(vText.body, startsWith('Bonjour,'));
    expect(vText.body, contains('pour tout renseignement complémentaire'));
    expect(vText.body, contains('Camille Test'));
    expect(vText.body, isNot(contains('Fait à')));
  });

  test('les blancs sont omis', () {
    final vText = buildTermination(
      vTexts,
      pLanguage: 'fr',
      pService: 'Streaming test',
      pToday: vToday,
      pAsMail: false,
    ).body;

    expect(vText, startsWith('Le 14 décembre 2026'));
    expect(vText, isNot(contains('Référence')));
  });

  Future<(MemoryClipboard, MemoryFileSharer)> open(WidgetTester pTester) async {
    final vClipboard = MemoryClipboard();
    final vSharer = MemoryFileSharer();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(
        TerminationScreen(
          service: 'Streaming test',
          today: vToday,
          effective: DateTime(2027, 1, 20),
          clipboard: vClipboard,
          sharer: vSharer,
        ),
      ),
    );

    return (vClipboard, vSharer);
  }

  testWidgets('saisir son nom met à jour le texte, qui se copie', (pTester) async {
    final (vClipboard, _) = await open(pTester);

    await pTester.enterText(find.byKey(const Key('termination-name')), 'Camille Test');
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('termination-copy')));
    await pTester.pumpAndSettle();

    expect(vClipboard.text, contains('Camille Test'));
    expect(find.text('Texte copié.'), findsOneWidget);
  });

  testWidgets('le mail se partage avec son objet, « dès que possible » retire la date', (
    pTester,
  ) async {
    final (_, vSharer) = await open(pTester);

    await pTester.tap(find.text('Mail'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('termination-soon')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('termination-share')));
    await pTester.pumpAndSettle();

    final vShared = vSharer.shared.single;
    expect(vShared.name, 'resiliation-mail.txt');
    expect(vShared.content, startsWith('Résiliation de mon contrat Streaming test'));
    expect(vShared.content, contains('première date possible'));
  });
}
