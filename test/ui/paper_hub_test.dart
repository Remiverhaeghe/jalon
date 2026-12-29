import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/paper_tree.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/ui/paper_hub.dart';

import '../support/localized.dart';

Paper _paper(String pId, PaperKind pKind, DateTime pPeriod) =>
    Paper(id: pId, folderId: 'f', kind: pKind, period: pPeriod);

Widget _hub(List<Paper> pPapers, {Set<PaperCategory> pMissing = const {}}) => localized(
  Scaffold(
    body: SingleChildScrollView(
      child: PaperHub(
        papers: pPapers,
        missing: pMissing,
        tile: (pPaper) => Text('ligne-${pPaper.id}', key: Key('t-${pPaper.id}')),
      ),
    ),
  ),
);

void main() {
  final vFew = [
    _paper('a', PaperKind.payslip, DateTime(2026, 4)),
    _paper('b', PaperKind.taxNotice, DateTime(2026)),
    _paper('c', PaperKind.identity, DateTime(2020)),
  ];

  testWidgets('avec peu de papiers tout s\'affiche, les tuiles disent combien il y en a', (
    pTester,
  ) async {
    await pTester.pumpWidget(_hub(vFew, pMissing: {PaperCategory.tax}));

    expect(find.byKey(const Key('t-a')), findsOneWidget);
    expect(find.byKey(const Key('t-b')), findsOneWidget);
    expect(find.byKey(const Key('hub-work')), findsOneWidget);
    expect(find.byKey(const Key('hub-missing-tax')), findsOneWidget);
    expect(find.byKey(const Key('hub-missing-work')), findsNothing);
  });

  testWidgets('toucher un sujet garde ses papiers, le retoucher rend tout', (pTester) async {
    await pTester.pumpWidget(_hub(vFew));

    await pTester.tap(find.byKey(const Key('hub-tax')));
    await pTester.pump();

    expect(find.byKey(const Key('t-b')), findsOneWidget);
    expect(find.byKey(const Key('t-a')), findsNothing);

    await pTester.tap(find.byKey(const Key('hub-tax')));
    await pTester.pump();

    expect(find.byKey(const Key('t-a')), findsOneWidget);
  });

  testWidgets('la recherche trouve par sorte ou par année', (pTester) async {
    await pTester.pumpWidget(_hub(vFew));

    await pTester.enterText(find.byKey(const Key('paper-search')), '2020');
    await pTester.pump();

    expect(find.byKey(const Key('t-c')), findsOneWidget);
    expect(find.byKey(const Key('t-a')), findsNothing);
  });

  testWidgets('au-delà de la limite, rien ne s\'affiche avant de choisir un sujet', (
    pTester,
  ) async {
    final vMany = [
      for (var vAt = 0; vAt < PaperHub.openLimit + 1; vAt++)
        _paper('p$vAt', PaperKind.payslip, DateTime(2026, 1 + vAt % 12)),
    ];
    await pTester.pumpWidget(_hub(vMany));

    expect(find.byKey(const Key('paper-hub-pick')), findsOneWidget);
    expect(find.byKey(const Key('t-p0')), findsNothing);

    await pTester.tap(find.byKey(const Key('hub-work')));
    await pTester.pump();

    expect(find.byKey(const Key('t-p0')), findsOneWidget);
  });
}
