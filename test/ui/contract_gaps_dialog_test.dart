import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/contract_check.dart';
import 'package:jalon/ui/contract_gaps_dialog.dart';

import '../support/localized.dart';

void main() {
  testWidgets('le dialogue liste chaque écart', (pTester) async {
    await pTester.pumpWidget(
      localized(
        Builder(
          builder: (pContext) => TextButton(
            key: const Key('open'),
            onPressed: () => showContractGaps(pContext, [
              ContractGap.salaryBelow,
              ContractGap.hoursDiffer,
            ]),
            child: const SizedBox(),
          ),
        ),
      ),
    );

    await pTester.tap(find.byKey(const Key('open')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('contract-gaps')), findsOneWidget);
    expect(find.byKey(const Key('contract-gap-salaryBelow')), findsOneWidget);
    expect(find.byKey(const Key('contract-gap-hoursDiffer')), findsOneWidget);
    expect(find.byKey(const Key('contract-gap-belowMinimum')), findsNothing);
  });
}
