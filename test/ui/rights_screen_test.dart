import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/convention_rights.dart';
import 'package:jalon/logic/payslip_job.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/ui/job_card.dart';
import 'package:jalon/ui/rights_screen.dart';

import '../support/localized.dart';

const _manager = RightsProfile(isManager: true, coefficient: 170, seniorityMonths: 48);
const _etam = RightsProfile(isManager: false, coefficient: 300, seniorityMonths: 90);

Future<void> open(
  WidgetTester pTester,
  RightsProfile pProfile, [
  List<Uri>? pOpened,
  bool pOk = true,
]) {
  pTester.view.physicalSize = const Size(800, 6000);
  pTester.view.devicePixelRatio = 1;
  addTearDown(pTester.view.reset);

  return pTester.pumpWidget(
    localized(
      RightsScreen(
        rights: syntecRights(pProfile),
        launcher: (pUri) async {
          pOpened?.add(pUri);

          return pOk;
        },
      ),
    ),
  );
}

void main() {
  testWidgets('les droits d\'un cadre se rangent par sujet, avec convention et loi côte à côte', (
    pTester,
  ) async {
    await open(pTester, _manager);

    expect(find.text('Primes'), findsOneWidget);
    expect(find.byKey(const Key('right-vacationBonus')), findsOneWidget);
    expect(find.textContaining('Au moins 10 % des congés payés'), findsOneWidget);
    expect(find.textContaining('3 mois'), findsWidgets);
    expect(find.textContaining('90 jours à 100 %'), findsOneWidget);
    expect(find.byKey(const Key('right-daysPackage')), findsOneWidget);
    expect(find.byKey(const Key('right-verdict-sickPay')), findsOneWidget);
  });

  testWidgets('un ETAM n\'a pas de forfait en jours et a deux paliers de maladie', (pTester) async {
    await open(pTester, _etam);

    expect(find.byKey(const Key('right-daysPackage')), findsNothing);
    expect(find.textContaining('60 jours à 100 %, puis 30 à 80 %'), findsOneWidget);
    expect(find.textContaining('1/4 de mois par an jusqu\'à 10 ans, 1/3 ensuite'), findsOneWidget);
  });

  testWidgets('chaque source s\'ouvre par son adresse officielle', (pTester) async {
    final vOpened = <Uri>[];
    await open(pTester, _manager, vOpened);

    await pTester.tap(find.byKey(const Key('right-src-law-notice')));
    await pTester.tap(find.byKey(const Key('right-src-conv-notice')));

    expect(vOpened.first.host, 'code.travail.gouv.fr');
    expect(vOpened.first.path, '/code-du-travail/l1234-1');
    expect(vOpened.last.host, 'www.legifrance.gouv.fr');
    expect(find.byKey(const Key('right-src-law-vacationBonus')), findsNothing);
  });

  testWidgets('un lien qui ne s\'ouvre pas le dit', (pTester) async {
    await open(pTester, _manager, null, false);

    await pTester.tap(find.byKey(const Key('right-src-conv-notice')));
    await pTester.pump();

    expect(find.text('Impossible d\'ouvrir le lien'), findsOneWidget);
  });

  testWidgets('la fiche du poste ouvre les droits, seulement pour un poste Syntec', (
    pTester,
  ) async {
    Widget card(String convention) => localized(
      Scaffold(
        body: SingleChildScrollView(
          child: JobCard(
            job: JobFacts(
              asOf: DateTime(2026, 11),
              convention: convention,
              coefficient: '170',
              enteredOn: DateTime(2022, 9),
            ),
            last: null,
            now: DateTime(2026, 12, 29),
          ),
        ),
      ),
    );
    await pTester.pumpWidget(card('Métallurgie'));
    expect(find.byKey(const Key('job-rights')), findsNothing);

    await pTester.pumpWidget(card('Syntec'));
    await pTester.tap(find.byKey(const Key('job-rights')));
    await pTester.pumpAndSettle();

    expect(find.text('Mes droits Syntec'), findsOneWidget);
  });

  testWidgets('la fiche du poste annonce un palier proche et des congés sous le minimum', (
    pTester,
  ) async {
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: SingleChildScrollView(
            child: JobCard(
              job: JobFacts(
                asOf: DateTime(2026, 11),
                convention: 'Syntec',
                coefficient: '170',
                enteredOn: DateTime(2021, 2, 10),
              ),
              last: PayslipFacts(period: DateTime(2026, 11), leavePrevAcquired: 2200),
              now: DateTime(2026, 1, 20),
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('job-step')), findsOneWidget);
    expect(find.textContaining('5 ans d\'ancienneté'), findsOneWidget);
    expect(find.byKey(const Key('job-leave-low')), findsOneWidget);
  });
}
