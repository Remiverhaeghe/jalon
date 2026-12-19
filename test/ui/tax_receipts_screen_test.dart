import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/logic/tax_receipts.dart';
import 'package:jalon/state/items_controller.dart';
import 'package:jalon/storage/item_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/tax_receipts_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  Future<SettingsController> open(WidgetTester pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(
      localized(TaxReceiptsScreen(settings: vSettings, clock: () => DateTime(2026, 12, 19, 10))),
    );
    await pTester.pumpAndSettle();

    return vSettings;
  }

  Future<void> addReceipt(
    WidgetTester pTester,
    ReceiptKind pKind,
    String pAmount, {
    String pLabel = '',
  }) async {
    await pTester.tap(find.byKey(const Key('receipt-add')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(Key('receipt-kind-${pKind.name}')));
    await pTester.enterText(find.byKey(const Key('receipt-amount')), pAmount);
    await pTester.enterText(find.byKey(const Key('receipt-label')), pLabel);
    await pTester.tap(find.byKey(const Key('receipt-save')));
    await pTester.pumpAndSettle();
  }

  testWidgets('sans reçu, l\'écran explique à quoi il sert', (pTester) async {
    await open(pTester);

    expect(find.textContaining('Range ici tes reçus'), findsOneWidget);
  });

  testWidgets('un don et une garde donnent chacun leur total, leur case et leur avantage', (
    pTester,
  ) async {
    final vSettings = await open(pTester);

    await addReceipt(pTester, ReceiptKind.donation, '100', pLabel: 'Asso');
    await addReceipt(pTester, ReceiptKind.childcare, '4000');

    expect(vSettings.taxReceipts, hasLength(2));
    expect(vSettings.taxReceipts.last.label, 'Asso');
    expect(find.text('Année 2026'), findsOneWidget);
    expect(find.textContaining('Case 7UF'), findsOneWidget);
    expect(find.textContaining('66,00'), findsOneWidget);
    expect(find.textContaining('Case 7GA'), findsOneWidget);
    expect(find.textContaining('750,00'), findsOneWidget);
    expect(find.textContaining('Estimation d\'après'), findsOneWidget);
  });

  testWidgets('une saisie sans montant n\'ajoute rien, un reçu se supprime', (pTester) async {
    final vSettings = await open(pTester);

    await addReceipt(pTester, ReceiptKind.homeHelp, '');
    expect(vSettings.taxReceipts, isEmpty);

    await addReceipt(pTester, ReceiptKind.homeHelp, '80');
    final vId = vSettings.taxReceipts.single.id;
    await pTester.tap(find.byKey(Key('receipt-remove-$vId')));
    await pTester.pumpAndSettle();

    expect(vSettings.taxReceipts, isEmpty);
  });

  testWidgets('les années se parcourent, chaque année a ses reçus', (pTester) async {
    final vSettings = await open(pTester);
    await vSettings.setTaxReceipts([
      TaxReceipt(
        id: 'vieux',
        kind: ReceiptKind.donation,
        date: DateTime(2025, 6),
        cents: 2000,
        label: 'Ancien',
      ),
    ]);
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('receipt-vieux')), findsNothing);

    await pTester.tap(find.byKey(const Key('receipts-previous')));
    await pTester.pumpAndSettle();

    expect(find.text('Année 2025'), findsOneWidget);
    expect(find.byKey(const Key('receipt-vieux')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('receipts-next')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('receipt-vieux')), findsNothing);
  });

  testWidgets('un reçu va au profil montré', (pTester) async {
    final vSettings = await open(pTester);
    await vSettings.setProfile(const Profile(id: 'paul', name: 'Paul'));
    await vSettings.setProfileView(const ProfileView.only('paul'));

    await addReceipt(pTester, ReceiptKind.donation, '10');

    expect(vSettings.taxReceipts.single.ownerId, 'paul');
  });
  Future<void> openWithPhoto(WidgetTester pTester, String? pText) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(
      localized(
        TaxReceiptsScreen(
          settings: vSettings,
          clock: () => DateTime(2026, 12, 19, 10),
          readPhoto: () async => pText,
        ),
      ),
    );
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('receipt-add')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('receipt-photo')));
    await pTester.pumpAndSettle();
  }

  testWidgets('la photo d\'un reçu remplit la famille, le montant et la date', (pTester) async {
    await openWithPhoto(
      pTester,
      'Crèche fictive\nAttestation de garde d\'enfant de moins de 6 ans\n'
      'Somme versée : 310,00 €\nLe 05/02/2026',
    );

    expect(find.byKey(const Key('receipt-photo-message')), findsOneWidget);
    expect(find.text('310,00'), findsOneWidget);

    await pTester.tap(find.byKey(const Key('receipt-save')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('receipt-total-childcare')), findsOneWidget);
  });

  testWidgets('une photo illisible ne change rien et le dit', (pTester) async {
    await openWithPhoto(pTester, 'bonjour');

    expect(find.byKey(const Key('receipt-photo-message')), findsOneWidget);
    expect(find.text('310,00'), findsNothing);
  });

  testWidgets('sans photo prise, rien n\'est modifié', (pTester) async {
    await openWithPhoto(pTester, null);

    expect(find.byKey(const Key('receipt-photo-message')), findsNothing);
  });
  testWidgets('un don de l\'an dernier sans don cette année est rappelé', (pTester) async {
    final vSettings = await open(pTester);
    await vSettings.setTaxReceipts([
      TaxReceipt(id: 'a', kind: ReceiptKind.donation, date: DateTime(2025, 6, 1), cents: 5000),
    ]);
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('receipts-missing')), findsOneWidget);

    await vSettings.setTaxReceipts([
      TaxReceipt(id: 'a', kind: ReceiptKind.donation, date: DateTime(2025, 6, 1), cents: 5000),
      TaxReceipt(id: 'b', kind: ReceiptKind.donation, date: DateTime(2026, 6, 1), cents: 5000),
    ]);
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('receipts-missing')), findsNothing);
  });
  testWidgets('le rappel de décembre se pose une seule fois dans les échéances', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vItems = ItemsController(MemoryItemStore(const []), clock: () => fixedNow);
    await vItems.load();
    await pTester.pumpWidget(
      localized(
        TaxReceiptsScreen(
          settings: vSettings,
          clock: () => DateTime(2026, 12, 19, 10),
          items: vItems,
        ),
      ),
    );
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(const Key('receipts-reminder')));
    await pTester.pumpAndSettle();

    expect(vItems.items, hasLength(1));
    expect(find.byKey(const Key('receipts-reminder')), findsNothing);
  });

  testWidgets('le bouton d\'export partage les reçus de l\'année en CSV', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setTaxReceipts([
      TaxReceipt(
        id: 'a',
        kind: ReceiptKind.donation,
        date: DateTime(2026, 3, 2),
        cents: 5050,
        label: 'Asso',
      ),
      TaxReceipt(id: 'b', kind: ReceiptKind.homeHelp, date: DateTime(2025, 5, 1), cents: 1000),
    ]);
    final vSharer = MemoryFileSharer();
    await pTester.pumpWidget(
      localized(
        TaxReceiptsScreen(
          settings: vSettings,
          clock: () => DateTime(2026, 12, 19, 10),
          sharer: vSharer,
        ),
      ),
    );
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('receipts-export')));
    await pTester.pumpAndSettle();

    expect(vSharer.shared.single.name, 'jalon-recus-2026.csv');
    expect(
      vSharer.shared.single.content,
      'date;famille;case;organisme;montant\n2026-03-02;donation;7UF;Asso;50,50\n'
      '\nfamille;case;depense;retenu;avantage\ndonation;7UF;50,50;50,50;33,33\n',
    );
  });
}
