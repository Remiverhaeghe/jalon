import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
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

  test('la roue ne se repeint que si une couleur change', () {
    BornePainter make(Color pGold) => BornePainter(
      marker: Colors.white,
      track: Colors.grey,
      subscription: pGold,
      upkeep: Colors.teal,
      warranty: Colors.blue,
    );

    expect(make(Colors.amber).shouldRepaint(make(Colors.amber)), isFalse);
    expect(make(Colors.amber).shouldRepaint(make(Colors.red)), isTrue);
  });

  testWidgets('la roue se peint dans toute sa taille', (pTester) async {
    await pTester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(body: BorneMark(size: 72)),
      ),
    );

    expect(find.byType(BorneMark), findsOneWidget);
    expect(wheelArcs, hasLength(3));
  });

  testWidgets('un écran vide peut montrer son propre dessin au lieu de la roue', (pTester) async {
    await pTester.pumpWidget(
      MaterialApp(
        theme: buildTheme(),
        home: const Scaffold(
          body: EmptyNote(
            text: 'Rien ici.',
            icon: Icons.savings_outlined,
            family: DueFamily.warranty,
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('empty-illustration')), findsOneWidget);
    expect(find.byIcon(Icons.savings_outlined), findsOneWidget);
    expect(find.byType(BorneMark), findsNothing);
  });
}
