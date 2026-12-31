import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/ui/stat_tile.dart';

void main() {
  testWidgets('une tuile étroite ne coupe ni la valeur ni le mot dessous', (pTester) async {
    await pTester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 150,
            child: StatTile(
              icon: Icons.account_balance_outlined,
              color: Colors.green,
              value: '4 trimestres de plus',
              caption: 'Retraite · cette année-là',
            ),
          ),
        ),
      ),
    );

    final vCaption = pTester.widget<Text>(find.text('Retraite · cette année-là'));

    expect(vCaption.maxLines, isNull);
    expect(vCaption.overflow, isNull);
    expect(find.byType(FittedBox), findsOneWidget);
    expect(pTester.takeException(), isNull);
  });
}
