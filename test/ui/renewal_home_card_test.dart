import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/renewal_home_card.dart';
import 'package:jalon/ui/renewal_timeline_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

JalonItem _later(String pId, DateTime pRenewal) => JalonItem(
  id: pId,
  family: DueFamily.subscription,
  name: 'Abonnement $pId',
  amountCents: 1000,
  period: BillingPeriod.monthly,
  renewal: pRenewal,
);

Future<ItemsController> _open(WidgetTester pTester, List<JalonItem> pItems) async {
  final vItems = ItemsController(MemoryItemStore(pItems), clock: () => fixedNow);
  await vItems.load();
  await pTester.pumpWidget(localized(Scaffold(body: RenewalHomeCard(items: vItems))));

  return vItems;
}

Finder _count(String pKey, String pText) =>
    find.descendant(of: find.byKey(Key(pKey)), matching: find.text(pText));

void main() {
  testWidgets('deux pastilles chiffrées : ce mois-ci en rouge, dans les trois mois en orange', (
    pTester,
  ) async {
    await _open(pTester, [
      sampleSubscription(),
      _later('b', DateTime(2027, 2, 1)),
      _later('c', DateTime(2027, 2, 10)),
    ]);

    expect(find.byKey(const Key('home-renewals')), findsOneWidget);
    expect(_count('home-renewals-urgent', '1'), findsOneWidget);
    expect(_count('home-renewals-soon', '2'), findsOneWidget);
  });

  testWidgets('sans échéance dans les trois mois, la carte est absente', (pTester) async {
    await _open(pTester, [_later('z', DateTime(2027, 9, 1))]);

    expect(find.byKey(const Key('home-renewals')), findsNothing);
  });

  testWidgets('un toucher ouvre la frise de l\'année', (pTester) async {
    await _open(pTester, [sampleSubscription()]);

    await pTester.tap(find.byKey(const Key('home-renewals')));
    await pTester.pumpAndSettle();

    expect(find.byType(RenewalTimelineScreen), findsOneWidget);
  });
}
