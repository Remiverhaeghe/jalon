import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/job_overview.dart';
import 'package:jalon/logic/pc_bridge.dart';
import 'package:jalon/storage/pc_bridge_store.dart';
import 'package:jalon/ui/offer_compare_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';
import 'backup_pc_test.dart' show MemoryPcLink;

JobOverview _overview() => JobOverview(
  period: DateTime(2026, 11),
  activityPercent: 100,
  grossCents: 300000,
  netCents: 225000,
  bonusYearCents: 0,
);

const _pcReady = PcBridge(host: '192.168.1.20', token: 'jeton-fictif');

Future<void> _open(WidgetTester pTester, {MemoryProofStore? pProofs, MemoryPcLink? pLink}) async {
  pTester.view.physicalSize = const Size(800, 3600);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(
    localized(
      OfferCompareScreen(
        overview: _overview(),
        now: DateTime(2026, 12, 20),
        currentLeaveDays: 25,
        proofs: pProofs,
        pcBridge: pLink == null ? null : MemoryPcBridgeStore(_pcReady),
        pcLink: pLink ?? MemoryPcLink(),
      ),
    ),
  );
}

String _field(WidgetTester pTester, String pKey) =>
    pTester.widget<TextField>(find.byKey(Key(pKey))).controller!.text;

void main() {
  testWidgets('l\'offre importée remplit le formulaire, « Annuler » le remet comme avant', (
    pTester,
  ) async {
    final vProofs = MemoryProofStore()
      ..text =
          'Rémunération brute annuelle : 45 000 € versés sur 13 mois. '
          'Vous bénéficiez de 27 jours de congés payés.';
    await _open(pTester, pProofs: vProofs);

    await pTester.tap(find.byKey(const Key('offer-import-pdf')));
    await pTester.pump();
    await pTester.pump();

    expect(_field(pTester, 'offer-annual'), '45000,00');
    expect(_field(pTester, 'offer-leave'), '27');
    expect(pTester.widget<ChoiceChip>(find.byKey(const Key('offer-months-13'))).selected, isTrue);
    expect(find.text('Rempli d\'après l\'offre : vérifie les chiffres.'), findsOneWidget);

    await pTester.pump(const Duration(milliseconds: 500));
    await pTester.tap(find.text('Annuler'));
    await pTester.pump();

    expect(_field(pTester, 'offer-annual'), '');
    expect(_field(pTester, 'offer-leave'), '');
    expect(pTester.widget<ChoiceChip>(find.byKey(const Key('offer-months-12'))).selected, isTrue);
  });

  testWidgets('un document illisible ne change rien et le dit', (pTester) async {
    final vProofs = MemoryProofStore()..text = 'Bonjour, merci de votre candidature.';
    await _open(pTester, pProofs: vProofs);

    await pTester.tap(find.byKey(const Key('offer-import-pdf')));
    await pTester.pump();
    await pTester.pump();

    expect(_field(pTester, 'offer-annual'), '');
    expect(find.textContaining('Rien de lisible'), findsOneWidget);
  });

  testWidgets('sans dossier de papiers, pas de carte d\'import', (pTester) async {
    await _open(pTester);

    expect(find.byKey(const Key('offer-import-card')), findsNothing);
  });

  testWidgets('une offre saisie montre l\'année, la valeur des congés et le brut horaire', (
    pTester,
  ) async {
    await _open(pTester);

    await pTester.enterText(find.byKey(const Key('offer-annual')), '43200');
    await pTester.enterText(find.byKey(const Key('offer-leave')), '27');
    await pTester.pump();

    expect(find.byKey(const Key('offer-year')), findsOneWidget);
    expect(find.byKey(const Key('offer-leave-value')), findsOneWidget);
    expect(find.byKey(const Key('offer-hourly')), findsOneWidget);
    expect(find.text('Avantages/mois (offre)'), findsOneWidget);
    expect(find.text('Avantages/mois (actuel)'), findsOneWidget);
  });

  testWidgets(
    'l\'offre posée par Tremplin se reprend, avec ses compétences, et passe en historique',
    (pTester) async {
      final vLink = MemoryPcLink()
        ..box['offre-exemple.json'] =
            '{"format":"jalon-offre","version":1,"name":"Société Exemple","annualGross":46000,'
            '"leaveDays":28,"skills":["Python","Docker"]}'
        ..box['autre.txt'] = 'rien';
      await _open(pTester, pProofs: MemoryProofStore(), pLink: vLink);

      await pTester.tap(find.byKey(const Key('offer-import-tremplin')));
      await pTester.pumpAndSettle();
      await pTester.tap(find.byKey(const Key('pcbox-file-1')));
      await pTester.tap(find.byKey(const Key('pcbox-get')));
      await pTester.pumpAndSettle();

      expect(_field(pTester, 'offer-annual'), '46000,00');
      expect(_field(pTester, 'offer-leave'), '28');
      expect(find.byKey(const Key('offer-skill-Python')), findsOneWidget);
      expect(find.byKey(const Key('offer-skill-Docker')), findsOneWidget);
      expect(vLink.history.keys, ['offre-exemple.json']);
      expect(vLink.box.keys, ['autre.txt']);
    },
  );

  testWidgets('un fichier du PC qui n\'est pas une offre le dit et reste dans la boîte', (
    pTester,
  ) async {
    final vLink = MemoryPcLink()..box['autre.txt'] = 'rien';
    await _open(pTester, pProofs: MemoryProofStore(), pLink: vLink);

    await pTester.tap(find.byKey(const Key('offer-import-tremplin')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('pcbox-get')));
    await pTester.pumpAndSettle();

    expect(find.text('Aucune offre de Tremplin dans ces fichiers.'), findsOneWidget);
    expect(vLink.box.keys, ['autre.txt']);
    expect(vLink.history, isEmpty);
  });

  testWidgets('une compétence se retire et s\'ajoute à la main', (pTester) async {
    final vProofs = MemoryProofStore()
      ..text = 'Stack : Python et Docker. 25 jours de congés payés.';
    await _open(pTester, pProofs: vProofs);

    await pTester.tap(find.byKey(const Key('offer-import-pdf')));
    await pTester.pump();
    await pTester.pump();

    expect(find.byKey(const Key('offer-skill-Python')), findsOneWidget);

    pTester.widget<InputChip>(find.byKey(const Key('offer-skill-Python'))).onDeleted!();
    await pTester.pump();

    expect(find.byKey(const Key('offer-skill-Python')), findsNothing);

    await pTester.enterText(find.byKey(const Key('offer-skill-add')), 'Symfony');
    await pTester.testTextInput.receiveAction(TextInputAction.done);
    await pTester.pump();

    expect(find.byKey(const Key('offer-skill-Symfony')), findsOneWidget);
  });
}
