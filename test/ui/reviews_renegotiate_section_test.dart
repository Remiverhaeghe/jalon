import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/ui/reviews_renegotiate_section.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets('la section liste les pistes les plus rentables, et se tait sans piste', (
    pTester,
  ) async {
    final vRisen = JalonItem(
      id: 'a',
      family: DueFamily.subscription,
      name: 'Forfait test',
      amountCents: 3000,
      period: BillingPeriod.monthly,
      priceChanges: [PriceChange(date: DateTime(2026, 1), fromCents: 2000, toCents: 3000)],
      promoUntil: DateTime(2027, 1, 20),
      promoNextCents: 3500,
    );
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: ReviewsRenegotiateSection(items: [vRisen], now: fixedNow),
        ),
      ),
    );

    expect(find.byKey(const Key('reviews-renegotiate')), findsOneWidget);
    expect(find.byKey(const Key('reneg-a')), findsOneWidget);
    expect(find.textContaining('prix en hausse'), findsOneWidget);
    expect(find.textContaining('promotion qui finit'), findsOneWidget);

    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: ReviewsRenegotiateSection(items: const [], now: fixedNow),
        ),
      ),
    );
    expect(find.byKey(const Key('reviews-renegotiate')), findsNothing);
  });
}
