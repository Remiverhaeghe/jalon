import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/logic/loans.dart';
import 'package:jalon/state/loans_store.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/loans_screen.dart';
import 'package:jalon/ui/statements_loans_section.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('ajouter un crédit, simuler un remboursement et un rachat, puis le supprimer', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(LoansScreen(settings: vSettings, now: fixedNow)));

    await pTester.tap(find.byKey(const Key('loan-add')));
    await pTester.pumpAndSettle();
    await pTester.tap(find.byKey(const Key('loan-save')));
    await pTester.pumpAndSettle();
    expect(vSettings.loans, isEmpty);

    await pTester.enterText(find.byKey(const Key('loan-name')), 'Prêt test');
    await pTester.enterText(find.byKey(const Key('loan-principal')), '10000');
    await pTester.enterText(find.byKey(const Key('loan-rate')), '6');
    await pTester.enterText(find.byKey(const Key('loan-months')), '120');
    await pTester.tap(find.byKey(const Key('loan-save')));
    await pTester.pumpAndSettle();

    final vLoan = vSettings.loans.single;
    expect(vLoan.rateBp, 600);
    expect(vLoan.months, 120);
    expect(find.byKey(Key('loan-remaining-${vLoan.id}')), findsOneWidget);
    expect(find.byKey(Key('loan-freed-${vLoan.id}')), findsOneWidget);

    await pTester.tap(find.byKey(Key('loan-${vLoan.id}')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('sim-lump')), '2000');
    await pTester.tap(find.byKey(const Key('sim-early-run')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('sim-early-result')), findsOneWidget);

    await pTester.enterText(find.byKey(const Key('sim-rate')), '3');
    await pTester.tap(find.byKey(const Key('sim-refi-run')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('sim-refi-result')), findsOneWidget);
    await pTester.tap(find.text('Fermer'));
    await pTester.pumpAndSettle();

    await pTester.tap(find.byKey(Key('loan-delete-${vLoan.id}')));
    await pTester.pumpAndSettle();
    expect(vSettings.loans, isEmpty);
  });

  testWidgets('un crédit fini n\'ouvre pas de simulation ; la rangée résume et ouvre l\'écran', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setLoan(
      Loan(
        id: 'a',
        name: 'Ancien test',
        principalCents: 100000,
        rateBp: 0,
        months: 10,
        firstPayment: DateTime(2020, 1, 5),
      ),
    );
    await vSettings.setLoan(
      Loan(
        id: 'b',
        name: 'Récent test',
        principalCents: 600000,
        rateBp: 0,
        months: 60,
        firstPayment: DateTime(2026, 11, 5),
      ),
    );
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: StatementsLoansSection(settings: vSettings, now: fixedNow),
        ),
      ),
    );

    expect(find.byKey(const Key('loans-summary')), findsOneWidget);
    await pTester.tap(find.byKey(const Key('loans-open')));
    await pTester.pumpAndSettle();
    expect(find.text('Remboursé'), findsOneWidget);
    await pTester.tap(find.byKey(const Key('loan-a')));
    await pTester.pumpAndSettle();
    expect(find.byKey(const Key('sim-lump')), findsNothing);
  });

  testWidgets('avec un dossier de papiers, un crédit s\'ajoute d\'abord par import', (
    pTester,
  ) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    final vPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(LoansScreen(settings: vSettings, now: fixedNow, papers: vPapers)),
    );

    expect(find.byKey(const Key('loans-import')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('loan-add')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('loan-add-import')), findsOneWidget);

    await pTester.tap(find.byKey(const Key('loan-add-manual')));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('loan-save')), findsOneWidget);
  });
}
