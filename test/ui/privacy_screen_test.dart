import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/ui/privacy_screen.dart';

import '../support/localized.dart';

void main() {
  testWidgets('l\'écran montre trois groupes courts', (pTester) async {
    await pTester.pumpWidget(localized(const PrivacyScreen()));

    expect(find.text('Ce que l\'appli garde'), findsOneWidget);
    expect(find.byKey(const Key('privacy-kept')), findsOneWidget);
    expect(find.byKey(const Key('privacy-never')), findsOneWidget);
    expect(find.byKey(const Key('privacy-gesture')), findsOneWidget);
    expect(find.text('Le solde saisi du compte'), findsOneWidget);
  });
}
