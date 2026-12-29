import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslip_job.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/ui/job_card.dart';

import '../support/localized.dart';

Widget card({String? convention = 'Syntec', int? gross, String coefficient = '170'}) => localized(
  Scaffold(
    body: SingleChildScrollView(
      child: JobCard(
        job: JobFacts(asOf: DateTime(2026, 11), convention: convention, coefficient: coefficient),
        last: gross == null ? null : PayslipFacts(period: DateTime(2026, 11), grossCents: gross),
        now: DateTime(2026, 11, 15),
      ),
    ),
  ),
);

void main() {
  testWidgets('un brut au-dessus du minimum Syntec le dit, avec une coche', (pTester) async {
    await pTester.pumpWidget(card(gross: 420000));

    expect(find.byKey(const Key('job-minimum')), findsOneWidget);
    expect(find.textContaining('Au-dessus du minimum'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_outline), findsOneWidget);
  });

  testWidgets('un brut en dessous dit ce qu\'il manque, avec un triangle ambre', (pTester) async {
    await pTester.pumpWidget(card(gross: 340000));

    expect(find.textContaining('il manque'), findsOneWidget);
    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
  });

  testWidgets('sans bulletin chiffré, le minimum se donne seul', (pTester) async {
    await pTester.pumpWidget(card());

    expect(find.textContaining('Minimum de la convention'), findsOneWidget);
    expect(find.byIcon(Icons.balance_outlined), findsOneWidget);
  });

  testWidgets('une autre convention ou un coefficient inconnu n\'affiche rien', (pTester) async {
    await pTester.pumpWidget(card(convention: 'Métallurgie', gross: 340000));
    expect(find.byKey(const Key('job-minimum')), findsNothing);

    await pTester.pumpWidget(card(coefficient: '999', gross: 340000));
    expect(find.byKey(const Key('job-minimum')), findsNothing);
  });
}
