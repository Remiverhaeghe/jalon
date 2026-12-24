import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/ui/figure_row.dart';

import '../support/localized.dart';

void main() {
  testWidgets('chaque chiffre porte son mot dessous, sous un titre court', (pTester) async {
    await pTester.pumpWidget(
      localized(
        const Scaffold(
          body: FigureRow(
            title: 'Compte courant',
            figures: [
              Figure(label: 'Entrées', value: '1 000,00 €'),
              Figure(label: 'Sorties', value: '800,00 €', color: Colors.red),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Compte courant'), findsOneWidget);
    expect(find.text('1 000,00 €'), findsOneWidget);
    expect(find.text('Entrées'), findsOneWidget);
    expect(find.text('800,00 €'), findsOneWidget);
    expect(find.text('Sorties'), findsOneWidget);
  });

  testWidgets('sans titre, seuls les chiffres s\'affichent', (pTester) async {
    await pTester.pumpWidget(
      localized(
        const Scaffold(
          body: FigureRow(
            figures: [Figure(label: 'Reste', value: '10,00 €')],
          ),
        ),
      ),
    );

    expect(find.text('Reste'), findsOneWidget);
  });

  testWidgets('une ligne de tableau met le montant à droite, le repère dessous', (pTester) async {
    await pTester.pumpWidget(
      localized(
        const Scaffold(
          body: LineRow(label: 'Courses', value: '120,00 €', hint: '12 déc.'),
        ),
      ),
    );

    expect(find.text('Courses'), findsOneWidget);
    expect(find.text('120,00 €'), findsOneWidget);
    expect(find.text('12 déc.'), findsOneWidget);
  });

  testWidgets('le tableau met les titres de colonnes une fois, puis une ligne par entrée', (
    pTester,
  ) async {
    await pTester.pumpWidget(
      localized(
        const Scaffold(
          body: FigureTable(
            headers: ['Entrées', 'Sorties'],
            entries: [
              (key: Key('row-a'), label: 'Janvier', cells: ['10 €', '8 €']),
              (key: Key('row-b'), label: 'Février', cells: ['12 €', '9 €']),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Entrées'), findsOneWidget);
    expect(find.byKey(const Key('row-a')), findsOneWidget);
    expect(find.text('Février'), findsOneWidget);
    expect(find.text('9 €'), findsOneWidget);
  });
}
