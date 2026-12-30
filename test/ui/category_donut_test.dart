import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/ui/category_donut.dart';

import '../support/localized.dart';

void main() {
  final vLines = [
    StatementLine(date: DateTime(2026, 11, 5), label: 'CB CARREFOUR MARKET', cents: -6000),
    StatementLine(date: DateTime(2026, 11, 8), label: 'PRLV ORANGE', cents: -3000),
  ];

  Future<void> open(WidgetTester pTester) async {
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: SingleChildScrollView(
            child: CategoryDonut(lines: vLines, rules: const {}),
          ),
        ),
      ),
    );
    await pTester.pumpAndSettle();
  }

  testWidgets('toucher une ligne de la légende montre sa part au centre, un second la lâche', (
    pTester,
  ) async {
    await open(pTester);
    expect(find.byKey(const Key('donut-picked-percent')), findsNothing);

    await pTester.tap(find.byKey(const Key('donut-row-bills')));
    await pTester.pump();

    expect(find.byKey(const Key('donut-picked-percent')), findsOneWidget);
    expect(find.text('33 %'), findsWidgets);
    expect(find.byKey(const Key('donut-merchant-PRLV ORANGE')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('donut-row-bills')));
    await pTester.pump();

    expect(find.byKey(const Key('donut-picked-percent')), findsNothing);
  });

  testWidgets('toucher la roue choisit la part sous le doigt, le centre la lâche', (pTester) async {
    await open(pTester);
    final vTop = pTester.getTopLeft(find.byKey(const Key('donut-ring')));

    await pTester.tapAt(vTop + const Offset(130, 20));
    await pTester.pump();

    expect(find.text('67 %'), findsWidgets);

    await pTester.tapAt(vTop + const Offset(100, 100));
    await pTester.pump();

    expect(find.byKey(const Key('donut-picked-percent')), findsNothing);
  });
}
