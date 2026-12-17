import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/rental_reminder.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/household_tax_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets('la zone choisie montre le calendrier, une date se pose dans les échéances', (
    pTester,
  ) async {
    final vItems = ItemsController(MemoryItemStore(), clock: () => fixedNow);
    await vItems.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vPapers = PapersController(
      MemoryPaperStore(
        const PaperData(
          folders: [PaperFolder(id: 'a', name: 'Paul Fictif')],
        ),
      ),
      clock: () => fixedNow,
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3000);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(HouseholdTaxScreen(items: vItems, settings: vSettings, papers: vPapers)),
    );

    expect(find.byKey(const Key('tax-declaration-0')), findsNothing);
    await pTester.tap(find.byKey(const Key('tax-zone-third')));
    await pTester.pumpAndSettle();
    expect(vSettings.taxZone, DeclarationZone.third);
    expect(find.byKey(const Key('tax-incomeBalance-4')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('tax-add-propertyDeadline')));
    await pTester.pumpAndSettle();
    expect(vItems.items.single.name, 'Taxe foncière à payer en ligne');

    // L'avis d'impôt de l'année manque au dossier de Paul ; « Je l'ai » le range
    expect(find.byKey(const Key('tax-missing-a')), findsOneWidget);
    await pTester.tap(find.byKey(const Key('tax-noted-a')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('tax-missing-none')), findsOneWidget);
    expect(vPapers.data.papers.single.kind, PaperKind.taxNotice);
  });
}
