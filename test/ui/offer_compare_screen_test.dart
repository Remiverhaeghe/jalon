import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/job_overview.dart';
import 'package:jalon/ui/offer_compare_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

JobOverview _overview() => JobOverview(
  period: DateTime(2026, 11),
  activityPercent: 100,
  grossCents: 300000,
  netCents: 225000,
  bonusYearCents: 0,
);

Future<void> _open(WidgetTester pTester, {MemoryProofStore? pProofs}) async {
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
}
