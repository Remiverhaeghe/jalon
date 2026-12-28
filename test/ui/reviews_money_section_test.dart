import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/profiles.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/state/budget_alert_refresh.dart';
import 'package:jalon/state/papers_controller.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/paper_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/reviews_money_section.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

StatementLine _line(int pMonth, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, 5), label: pLabel, cents: pCents);

void main() {
  Future<void> openAccounts(
    WidgetTester pTester,
    List<StatementAccount> pAccounts, {
    ProfileView pView = const ProfileView.all(),
  }) async {
    final vPapers = PapersController(MemoryPaperStore(), clock: () => fixedNow);
    await vPapers.load();
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await vSettings.setProfileView(pView);
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: SingleChildScrollView(
            child: ReviewsMoneySection(
              papers: vPapers,
              settings: vSettings,
              accountsLoader: (_) async => pAccounts,
            ),
          ),
        ),
      ),
    );
    await pTester.pump();
  }

  Future<void> open(WidgetTester pTester, List<StatementLine> pLines) => openAccounts(pTester, [
    if (pLines.isNotEmpty) (label: 'Compte test', ownerId: '', lines: pLines),
  ]);

  testWidgets('les relevés rangés chiffrent l\'année et montrent où part l\'argent', (
    pTester,
  ) async {
    await open(pTester, [
      _line(10, 'Salaire fictif', 300000),
      _line(10, 'Carrefour', -60000),
      _line(11, 'Salaire fictif', 300000),
      _line(11, 'Carrefour', -40000),
      _line(11, 'VIR LIVRET A', -50000),
    ]);

    expect(find.byKey(const Key('reviews-money')), findsOneWidget);
    expect(find.text('2 derniers mois'), findsOneWidget);
    expect(find.byKey(const Key('flow-bar')), findsOneWidget);
    expect(find.byKey(const Key('flow-groceries')), findsOneWidget);
  });

  testWidgets('sans relevé lisible, rien ne s\'affiche', (pTester) async {
    await open(pTester, const []);

    expect(find.byKey(const Key('reviews-money')), findsNothing);
  });

  testWidgets('deux comptes : un bilan par compte, puis le bilan de tous les comptes', (
    pTester,
  ) async {
    await openAccounts(pTester, [
      (
        label: 'Banque A · Courant',
        ownerId: '',
        lines: [_line(10, 'Salaire fictif', 300000), _line(10, 'Carrefour', -60000)],
      ),
      (
        label: 'Banque B · Joint',
        ownerId: '',
        lines: [_line(10, 'Loyer fictif', 100000), _line(10, 'Carrefour', -40000)],
      ),
    ]);

    expect(find.byKey(const Key('reviews-account-Banque A · Courant')), findsOneWidget);
    expect(find.byKey(const Key('reviews-account-Banque B · Joint')), findsOneWidget);
    expect(find.text('Tous les comptes · dernier mois'), findsOneWidget);
  });

  testWidgets('un compte d\'un autre profil n\'est pas montré', (pTester) async {
    await openAccounts(pTester, [
      (label: 'Compte de Marc', ownerId: 'marc', lines: [_line(10, 'Salaire fictif', 300000)]),
    ], pView: const ProfileView.only('lea'));

    expect(find.byKey(const Key('reviews-money')), findsNothing);
  });
}
