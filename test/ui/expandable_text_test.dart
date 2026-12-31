import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/ui/expandable_text.dart';

void main() {
  const vLong =
      'Un texte volontairement long pour dépasser deux lignes dans une colonne étroite, afin de '
      'vérifier qu\'il s\'affiche en entier, sans repli ni bouton à toucher.';

  testWidgets('le texte s\'affiche en entier, sans plus à toucher', (pTester) async {
    await pTester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: SizedBox(width: 200, child: ExpandableText(vLong))),
      ),
    );

    final vText = pTester.widget<Text>(find.text(vLong));

    expect(vText.maxLines, isNull);
    expect(find.byIcon(Icons.add_circle_outline), findsNothing);
    expect(find.byIcon(Icons.remove_circle_outline), findsNothing);
  });
}
