import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/l10n/gen/app_localizations_fr.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/text_clipboard.dart';
import 'package:jalon/ui/letter_text.dart';
import 'package:jalon/ui/letters_screen.dart';

import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  final vTexts = AppLocalizationsFr();
  final vToday = DateTime(2026, 12, 14);

  String body(LetterKind pKind, {DateTime? pDate, bool pMail = false, String pName = ''}) =>
      buildLetter(
        vTexts,
        pKind: pKind,
        pLanguage: 'fr',
        pToday: vToday,
        pAsMail: pMail,
        pDetail: 'Détail test',
        pName: pName,
        pDate: pDate,
      ).body;

  test('la contestation cite le prélèvement, avec ou sans date', () {
    expect(body(LetterKind.dispute), contains('que je ne m\'explique pas : Détail test.'));
    expect(
      body(LetterKind.dispute, pDate: DateTime(2026, 12, 2)),
      contains('effectué le 2 décembre 2026, que je ne m\'explique pas : Détail test.'),
    );
    expect(body(LetterKind.dispute), contains('m\'en indiquer le motif'));
  });

  test('la relance rappelle la demande et sa date d\'envoi', () {
    expect(body(LetterKind.followUp), contains('au sujet de ma demande : Détail test.'));
    expect(
      body(LetterKind.followUp, pDate: DateTime(2026, 11, 20)),
      contains('de ma demande du 20 novembre 2026 : Détail test.'),
    );
    expect(body(LetterKind.followUp), contains('où en est son traitement'));
  });

  test('la demande de remboursement cite les frais', () {
    expect(body(LetterKind.fees), contains('les frais suivants : Détail test.'));
    expect(
      body(LetterKind.fees, pDate: DateTime(2026, 12, 2)),
      contains('prélevés le 2 décembre 2026'),
    );
  });

  test('le changement d\'adresse donne la nouvelle adresse et la date d\'effet', () {
    expect(body(LetterKind.address), contains('Voici ma nouvelle adresse : Détail test.'));
    expect(
      body(LetterKind.address, pDate: DateTime(2027, 1, 5)),
      contains('à compter du 5 janvier 2027. Voici ma nouvelle adresse : Détail test.'),
    );
  });

  test('le mail a l\'objet du courrier et pas de lieu', () {
    final vMail = buildLetter(
      vTexts,
      pKind: LetterKind.fees,
      pLanguage: 'fr',
      pToday: vToday,
      pAsMail: true,
      pDetail: 'x',
    );

    expect(vMail.subject, 'Demande de remboursement de frais');
    expect(vMail.body, startsWith('Bonjour,'));
    expect(vMail.body, contains('Bien cordialement,'));
  });

  Future<(MemoryClipboard, MemoryFileSharer)> open(WidgetTester pTester) async {
    final vClipboard = MemoryClipboard();
    final vSharer = MemoryFileSharer();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(LettersScreen(today: vToday, clipboard: vClipboard, sharer: vSharer)),
    );

    return (vClipboard, vSharer);
  }

  testWidgets('choisir un type et saisir le détail met à jour le texte, qui se copie', (
    pTester,
  ) async {
    final (vClipboard, _) = await open(pTester);

    await pTester.tap(find.byKey(const Key('letter-kind-fees')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('letter-detail')), 'Commission test 8 €');
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('letter-copy')));
    await pTester.pumpAndSettle();

    expect(vClipboard.text, contains('rembourser les frais suivants : Commission test 8 €.'));
    expect(find.text('Texte copié.'), findsOneWidget);
  });

  testWidgets('le mail se partage avec son objet', (pTester) async {
    final (_, vSharer) = await open(pTester);

    await pTester.tap(find.text('Mail'));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('letter-share')));
    await pTester.pumpAndSettle();

    final vShared = vSharer.shared.single;
    expect(vShared.name, 'courrier-mail.txt');
    expect(vShared.content, startsWith('Contestation d\'un prélèvement'));
  });
}
