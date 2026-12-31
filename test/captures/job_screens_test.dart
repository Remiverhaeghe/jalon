@Tags(['captures'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslip_job.dart';
import 'package:jalon/logic/payslip_codec.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/logic/work_contract.dart';
import 'package:jalon/state/job_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/state/work_contract_store.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/job_overview_card.dart';

import '../support/localized.dart';
import 'captures_test.dart' show captureScreen, loadCaptureFonts;

/// Le foyer fictif : un poste Syntec à 80 %, six bulletins et un contrat lu.
Future<SettingsController> _settings() async {
  final vSettings = SettingsController(MemorySettingsStore({'helpSeen': true}));
  await vSettings.load();
  await vSettings.setRawSetting(
    'payslips',
    payslipsToJson([
      for (var vMonth = 6; vMonth <= 11; vMonth++)
        PayslipFacts(
          period: DateTime(2026, vMonth),
          grossCents: 312000 + vMonth * 500,
          netBeforeTaxCents: 245000 + vMonth * 400,
          netCents: 228000 + vMonth * 380,
          taxableCents: 250000,
          activityPercent: 80,
          withholdingPermille: 68,
          leaveCurBalance: 1450 + vMonth * 20,
        ),
    ]),
  );
  await vSettings.setJob(
    '',
    JobFacts(
      asOf: DateTime(2026, 11),
      employer: 'Entreprise Fictive',
      title: 'Développeur',
      convention: 'Syntec',
      coefficient: '170',
      enteredOn: DateTime(2022, 3, 7),
    ),
  );
  await setWorkContract(
    vSettings,
    '',
    const WorkContract(
      type: ContractType.cdi,
      trialMonths: 4,
      noticeMonths: 3,
      monthlyGrossCents: 330000,
      weeklyHours: 28,
    ),
  );

  return vSettings;
}

void main() {
  setUpAll(loadCaptureFonts);

  testWidgets('mon emploi avec le contrat et le contrôle', (pTester) async {
    pTester.view.physicalSize = const Size(1080, 2340);
    pTester.view.devicePixelRatio = 3;
    pTester.platformDispatcher.localeTestValue = const Locale('fr');
    pTester.platformDispatcher.localesTestValue = const [Locale('fr')];
    addTearDown(pTester.view.reset);
    addTearDown(pTester.platformDispatcher.clearLocaleTestValue);
    addTearDown(pTester.platformDispatcher.clearLocalesTestValue);
    final vSettings = await _settings();

    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              JobOverviewCard(
                settings: vSettings,
                ownerId: '',
                slips: vSettings.payslips,
                now: DateTime(2026, 12, 6, 10),
                job: vSettings.jobOf(''),
              ),
            ],
          ),
        ),
      ),
    );
    await pTester.pumpAndSettle();

    await captureScreen('16-mon-emploi');
  });
}
