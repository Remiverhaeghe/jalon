import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/ui/inventory_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

JalonItem appliance(String pId, DateTime pBought, {int? price}) => JalonItem(
  id: pId,
  family: DueFamily.warranty,
  name: 'Appareil $pId',
  purchased: pBought,
  warrantyMonths: 24,
  amountCents: price,
);

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('les appareils montrent leur âge, leur prix et le total', (pTester) async {
    final vItems = ItemsController(
      MemoryItemStore([
        appliance('vieux', DateTime(2014, 5, 1), price: 60000),
        appliance('neuf', DateTime(2026, 3, 1), price: 40000),
      ]),
      clock: () => fixedNow,
    );
    await vItems.load();

    await pTester.pumpWidget(localized(InventoryScreen(items: vItems)));

    expect(find.byKey(const Key('inventory-vieux')), findsOneWidget);
    expect(find.byKey(const Key('inventory-neuf')), findsOneWidget);
    expect(find.textContaining('12 ans'), findsOneWidget);
    expect(find.textContaining('10 ans ou plus : à surveiller'), findsOneWidget);
    expect(find.textContaining('1 000,00'), findsOneWidget);
  });

  testWidgets('sans garantie datée, l\'écran le dit', (pTester) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();

    await pTester.pumpWidget(localized(InventoryScreen(items: vItems)));

    expect(find.text('Aucune garantie avec une date d\'achat pour le moment.'), findsOneWidget);
  });
}
