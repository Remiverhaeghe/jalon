import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslip_job.dart';
import 'package:jalon/state/job_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/job_screen.dart';

import '../support/fakes.dart';
import '../support/localized.dart';

void main() {
  testWidgets('« Mon emploi » montre la carte du poste et suit les changements', (pTester) async {
    final vSettings = SettingsController(MemorySettingsStore());
    await vSettings.load();
    await pTester.pumpWidget(localized(JobScreen(settings: vSettings, now: fixedNow)));

    expect(find.text('Mon emploi'), findsWidgets);
    expect(find.byKey(const Key('job-empty')), findsOneWidget);
    expect(find.byKey(const Key('job-overview')), findsNothing);

    await vSettings.setJob('', JobFacts(asOf: DateTime(2026, 3), title: 'Développeuse exemple'));
    await pTester.pumpAndSettle();

    expect(find.byKey(const Key('job-overview')), findsOneWidget);
    expect(find.byKey(const Key('job-empty')), findsNothing);
  });
}
