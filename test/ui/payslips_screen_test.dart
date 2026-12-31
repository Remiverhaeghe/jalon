import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/payslips_screen.dart';

import '../support/localized.dart';

Future<SettingsController> open(WidgetTester pTester, [Map<String, Object?>? pSaved]) async {
  final vSettings = SettingsController(MemorySettingsStore(pSaved ?? {}));
  await vSettings.load();
  pTester.view.physicalSize = const Size(800, 3200);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);
  await pTester.pumpWidget(localized(PayslipsScreen(settings: vSettings)));

  return vSettings;
}

Map<String, Object?> slip(String pPeriod, int pRate) => {'period': pPeriod, 'rate': pRate};

void main() {
  testWidgets('un bulletin dont le papier est rangé est marqué', (pTester) async {
    final vSettings = SettingsController(
      MemorySettingsStore({
        'payslips': [slip('2026-03-01', 138500), slip('2026-04-01', 138500)],
      }),
    );
    await vSettings.load();
    final vPapers = PapersController(
      MemoryPaperStore(
        PaperData(
          folders: const [PaperFolder(id: 'f', name: 'Dossier test')],
          papers: [
            Paper(id: 'p', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2026, 3)),
          ],
        ),
      ),
    );
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(PayslipsScreen(settings: vSettings, papers: vPapers)));

    expect(find.text('papier rangé'), findsOneWidget);
  });

  testWidgets('sans bulletin, l\'écran invite à en ajouter un', (pTester) async {
    await open(pTester);

    expect(find.text('Aucun bulletin saisi. Ajoute le premier.'), findsOneWidget);
  });

  testWidgets('deux bulletins au même taux ne signalent rien', (pTester) async {
    await open(pTester, {
      'payslips': [slip('2026-03-01', 138500), slip('2026-04-01', 138500)],
    });

    expect(find.byKey(const Key('payslips-ok')), findsOneWidget);
  });

  testWidgets('une hausse du taux est signalée', (pTester) async {
    await open(pTester, {
      'payslips': [slip('2026-03-01', 100000), slip('2026-04-01', 105000)],
    });

    expect(find.textContaining('le taux horaire monte de 5,00 %'), findsOneWidget);
  });

  testWidgets('ajouter un bulletin le range dans les réglages', (pTester) async {
    final vSettings = await open(pTester);

    await pTester.tap(find.byKey(const Key('payslip-add')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('payslip-base')), '2100,50');
    await pTester.enterText(find.byKey(const Key('payslip-rate')), '13,85');
    await pTester.tap(find.byKey(const Key('payslip-save')));
    await pTester.pumpAndSettle();

    final vSlip = vSettings.payslips.single;
    expect(vSlip.baseCents, 210050);
    expect(vSlip.rateTenThousandths, 138500);
    expect(find.textContaining('2\u202f100,50'), findsOneWidget);
  });

  testWidgets('retirer un bulletin le supprime', (pTester) async {
    final vSettings = await open(pTester, {
      'payslips': [slip('2026-03-01', 138500)],
    });

    await pTester.tap(find.byKey(Key('slip-delete-${DateTime(2026, 3).toIso8601String()}')));
    await pTester.pumpAndSettle();

    expect(vSettings.payslips, isEmpty);
  });

  testWidgets('le minimum de la convention signale un salaire de base trop bas', (pTester) async {
    final vSettings = await open(pTester, {
      'payslips': [
        {'period': '2026-03-01', 'base': 200000},
      ],
    });

    await pTester.tap(find.byKey(const Key('payslip-limits')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('limit-minimum')), '2100');
    await pTester.tap(find.byKey(const Key('limit-save')));
    await pTester.pumpAndSettle();

    expect(vSettings.payslipMinimumBase, 210000);
    expect(vSettings.payslipLeaveCenti, 2500);
    expect(find.textContaining('sous le minimum'), findsOneWidget);
  });

  test('un droit aux congés nul revient à 25 jours et un minimum nul se retire', () async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();

    await vSettings.setPayslipLimits(pLeaveCenti: 3000, pMinimumBaseCents: 150000);
    expect(vSettings.payslipLeaveCenti, 3000);
    expect(vSettings.payslipMinimumBase, 150000);

    await vSettings.setPayslipLimits();
    expect(vSettings.payslipLeaveCenti, 2500);
    expect(vSettings.payslipMinimumBase, isNull);
  });

  test('les bulletins du réglage sont relus triés', () async {
    final vSettings = SettingsController(
      MemorySettingsStore({
        'payslips': [slip('2026-05-01', 1), slip('2026-03-01', 2)],
      }),
    );
    await vSettings.load();

    expect(vSettings.payslips.map((PayslipFacts pSlip) => pSlip.period.month), [3, 5]);
  });

  testWidgets('avec des papiers, « Ajouter » propose d\'abord l\'import, puis la saisie', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore({}));
    await vSettings.load();
    final vPapers = PapersController(MemoryPaperStore(const PaperData()));
    await vPapers.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(PayslipsScreen(settings: vSettings, papers: vPapers)));

    await pTester.tap(find.byKey(const Key('payslip-add')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('payslip-add-import')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('payslip-add-manual')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('payslip-base')), findsOneWidget);
  });
}
