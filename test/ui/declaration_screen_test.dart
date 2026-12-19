import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';
import 'package:jalon/logic/declaration_sheet.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/tax_receipts.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/logic/year_tax_summary.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/declaration_screen.dart';

import '../support/localized.dart';

void main() {
  Future<SettingsController> open(
    WidgetTester pTester, {
    bool pFilled = true,
    FileSharer pSharer = const SystemFileSharer(),
  }) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    if (pFilled) {
      await vSettings.setRental(
        const RentalData(
          units: [RentalUnit(id: 'u', name: 'Studio fictif')],
          rents: [RentalRent(unitId: 'u', year: 2026, cents: 600000)],
        ),
      );
      await vSettings.setTaxReceipts([
        TaxReceipt(id: 'r', kind: ReceiptKind.donation, date: DateTime(2026, 6, 1), cents: 10000),
      ]);
    }
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(
        DeclarationScreen(
          settings: vSettings,
          clock: () => DateTime(2026, 12, 19, 10),
          sharer: pSharer,
        ),
      ),
    );
    await pTester.pumpAndSettle();

    return vSettings;
  }

  testWidgets('sans rien à reporter, l\'écran l\'explique', (pTester) async {
    await open(pTester, pFilled: false);

    expect(find.byKey(const Key('decl-empty')), findsOneWidget);
    expect(find.byKey(const Key('decl-share')), findsNothing);
  });

  testWidgets('les cases de la 2044, de la 2042 et des reçus sont réunies', (pTester) async {
    await open(pTester);

    expect(find.byKey(const Key('decl-box-211')), findsOneWidget);
    expect(find.byKey(const Key('decl-box-4BE')), findsOneWidget);
    expect(find.byKey(const Key('decl-box-7UF')), findsOneWidget);
    expect(find.byKey(const Key('decl-empty')), findsNothing);
  });

  testWidgets('une autre année n\'a pas les mêmes cases', (pTester) async {
    await open(pTester);

    await pTester.tap(find.byKey(const Key('decl-previous')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('decl-box-211')), findsNothing);
    expect(find.byKey(const Key('decl-empty')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('decl-next')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('decl-box-211')), findsOneWidget);
  });

  testWidgets('le PDF à imprimer est partagé', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, pSharer: vSharer);

    await pTester.runAsync(() async {
      await pTester.tap(find.byKey(const Key('decl-share')));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes.single.name, 'declaration-2026.pdf');
    expect(vSharer.sharedBytes.single.mime, 'application/pdf');
  });
  testWidgets('le bilan de l\'année résume loyers, régime, avantage et acompte', (pTester) async {
    final vSettings = await open(pTester);
    await vSettings.setTaxInstallmentCents(8000);
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('decl-summary-rents')), findsOneWidget);
    expect(find.byKey(const Key('decl-summary-taxable')), findsOneWidget);
    expect(find.byKey(const Key('decl-summary-benefit')), findsOneWidget);
    expect(find.byKey(const Key('decl-summary-installment')), findsOneWidget);
    expect(find.textContaining('micro, le plus favorable'), findsOneWidget);
  });

  testWidgets('sans rien à résumer, pas de bilan', (pTester) async {
    await open(pTester, pFilled: false);

    expect(find.byKey(const Key('decl-summary-rents')), findsNothing);
  });
  testWidgets('le bilan figure aussi dans le PDF partagé', (pTester) async {
    final vSharer = MemoryFileSharer();
    final vSettings = await open(pTester, pSharer: vSharer);
    await vSettings.setTaxInstallmentCents(8000);
    await pTester.pumpAndSettle();

    await pTester.runAsync(() async {
      await pTester.tap(find.byKey(const Key('decl-share')));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes, hasLength(1));
  });
  testWidgets('les lignes du PDF commencent par le bilan, puis les cases par formulaire', (
    pTester,
  ) async {
    List<String> lines = const [];
    const vRental = RentalData(
      units: [RentalUnit(id: 'u', name: 'Studio fictif')],
      rents: [RentalRent(unitId: 'u', year: 2026, cents: 600000)],
    );
    await pTester.pumpWidget(
      localized(
        Builder(
          builder: (pContext) {
            lines = declarationPdfLines(
              AppLocalizations.of(pContext),
              declarationBoxes(vRental, const [], 2026),
              (pCents) => '$pCents',
              pSummary: yearTaxSummary(vRental, const [], 0, 2026),
            );

            return const SizedBox();
          },
        ),
      ),
    );

    expect(lines.first, startsWith('# '));
    expect(lines.any((pLine) => pLine.contains('600000')), isTrue);
    expect(lines.indexWhere((pLine) => pLine.contains('2044')), greaterThan(0));
  });
  testWidgets('le PDF chiffré demande un mot de passe d\'au moins 8 caractères', (pTester) async {
    final vSharer = MemoryFileSharer();
    await open(pTester, pSharer: vSharer);

    await pTester.tap(find.byKey(const Key('decl-share-sealed')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('accounting-password')), 'court');
    await pTester.tap(find.byKey(const Key('accounting-password-ok')));
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes, isEmpty);

    await pTester.enterText(find.byKey(const Key('accounting-password')), 'motdepasse-long');
    await pTester.runAsync(() async {
      await pTester.tap(find.byKey(const Key('accounting-password-ok')));
      await Future<void>.delayed(const Duration(seconds: 1));
    });
    await pTester.pumpAndSettle();

    expect(vSharer.sharedBytes.single.name, 'declaration-2026-chiffre.pdf');
  });
}
