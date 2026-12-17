import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/ui/borne_mark.dart';
import 'package:jalon/ui/theme.dart';

void main() {
  testWidgets('un écran vide montre la borne, le titre et le texte', (pTester) async {
    await pTester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: EmptyNote(title: 'Rien encore', text: 'Ajoute une échéance.'),
        ),
      ),
    );

    expect(find.byType(BorneMark), findsOneWidget);
    expect(find.text('Rien encore'), findsOneWidget);
    expect(find.text('Ajoute une échéance.'), findsOneWidget);
  });

  test('la borne ne se repeint que si une couleur change', () {
    const vA = BornePainter(
      stone: Colors.white,
      cap: Colors.amber,
      letter: Colors.black,
      base: Colors.teal,
    );
    const vB = BornePainter(
      stone: Colors.white,
      cap: Colors.amber,
      letter: Colors.black,
      base: Colors.teal,
    );
    const vC = BornePainter(
      stone: Colors.white,
      cap: Colors.red,
      letter: Colors.black,
      base: Colors.teal,
    );

    expect(vA.shouldRepaint(vB), isFalse);
    expect(vA.shouldRepaint(vC), isTrue);
  });
}
