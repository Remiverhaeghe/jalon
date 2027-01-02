import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/ui/statement_month_compare.dart';

import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('deux mois côte à côte avec l\'écart par famille', (pTester) async {
    final vLines = [
      StatementLine(date: DateTime(2026, 1, 5), label: 'CARREFOUR MARKET', cents: -30000),
      StatementLine(date: DateTime(2026, 2, 6), label: 'CARREFOUR MARKET', cents: -45000),
    ];
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: StatementMonthCompare.of(
            lines: vLines,
            months: {DateTime(2026, 2), DateTime(2026, 1)},
            rules: const {},
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('statements-compare')), findsOneWidget);
    expect(find.byKey(const Key('compare-groceries')), findsOneWidget);
    expect(find.textContaining('+'), findsOneWidget);
  });
}
