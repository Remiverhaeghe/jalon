import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/raise_request.dart';
import 'package:jalon/ui/raise_request_screen.dart';

import '../support/localized.dart';

const _facts = RaiseFacts(
  seniorityYears: 3,
  monthsSinceRaise: 18,
  gridRisePermille: 80,
  salaryRisePermille: 30,
);

Future<void> _open(WidgetTester pTester, RaiseFacts pFacts) async {
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(RaiseRequestScreen(facts: pFacts)));
}

String _text(WidgetTester pTester) =>
    pTester.widget<SelectableText>(find.byKey(const Key('raise-text'))).data!;

void main() {
  testWidgets('chaque argument établi est gardé d\'office et se retire d\'un geste', (
    pTester,
  ) async {
    await _open(pTester, _facts);

    expect(_text(pTester), contains('depuis 3 ans'));
    expect(_text(pTester), contains('18 mois'));
    expect(_text(pTester), contains('8,0 %'));

    await pTester.tap(find.byKey(const Key('raise-arg-lastRaise')));
    await pTester.pump();

    expect(find.byKey(const Key('raise-arg-lastRaise-off')), findsOneWidget);
    expect(_text(pTester), isNot(contains('18 mois')));
    expect(_text(pTester), contains('depuis 3 ans'));

    await pTester.tap(find.byKey(const Key('raise-arg-lastRaise')));
    await pTester.pump();

    expect(_text(pTester), contains('18 mois'));
  });

  testWidgets('la demande chiffrée s\'ajoute au message, « sans chiffre » la retire', (
    pTester,
  ) async {
    await _open(pTester, _facts);

    expect(_text(pTester), isNot(contains('revalorisation')));

    await pTester.tap(find.byKey(const Key('raise-ask-5')));
    await pTester.pump();

    expect(_text(pTester), contains('revalorisation d\'environ 5 %'));

    await pTester.tap(find.byKey(const Key('raise-ask-0')));
    await pTester.pump();

    expect(_text(pTester), isNot(contains('revalorisation')));
  });

  testWidgets('sans argument établi, seule la demande est proposée', (pTester) async {
    await _open(pTester, const RaiseFacts());

    expect(find.byKey(const Key('raise-arg-seniority')), findsNothing);
    expect(find.byKey(const Key('raise-ask-3')), findsOneWidget);
    expect(_text(pTester), contains('Je souhaite faire le point'));
  });
}
