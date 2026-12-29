import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslip_job.dart';
import 'package:jalon/state/job_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/job_edit_dialog.dart';
import 'package:jalon/ui/payslips_screen.dart';

import '../support/localized.dart';

void main() {
  test('une date se lit en jj/mm/aaaa et seulement si elle existe', () {
    expect(parseJobDate('01/09/2022'), DateTime(2022, 9));
    expect(parseJobDate(' 5/3/2021 '), DateTime(2021, 3, 5));
    expect(parseJobDate('31/02/2022'), isNull);
    expect(parseJobDate('01/09/22'), isNull);
    expect(parseJobDate('01/09/1900'), isNull);
    expect(parseJobDate(''), isNull);
  });

  testWidgets('le poste se corrige à la main depuis sa carte', (pTester) async {
    final vSettings = SettingsController(
      MemorySettingsStore({
        'jobs': {'': JobFacts(asOf: DateTime(2026, 3), employer: 'SAS Exemple').toJson()},
      }),
    );
    await vSettings.load();
    pTester.view.physicalSize = const Size(800, 3200);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(localized(PayslipsScreen(settings: vSettings)));
    await pTester.pump();

    await pTester.tap(find.byKey(const Key('job-edit')));
    await pTester.pumpAndSettle();
    await pTester.enterText(find.byKey(const Key('job-edit-convention')), 'Syntec');
    await pTester.enterText(find.byKey(const Key('job-edit-coefficient')), '170');
    await pTester.enterText(find.byKey(const Key('job-edit-entered')), '31/02/2022');
    await pTester.tap(find.byKey(const Key('job-edit-save')));
    await pTester.pump();

    expect(find.text('Date non valide'), findsOneWidget);

    await pTester.enterText(find.byKey(const Key('job-edit-entered')), '01/09/2022');
    await pTester.tap(find.byKey(const Key('job-edit-save')));
    await pTester.pumpAndSettle();

    final vJob = vSettings.jobOf('');
    expect(vJob?.employer, 'SAS Exemple');
    expect(vJob?.convention, 'Syntec');
    expect(vJob?.coefficient, '170');
    expect(vJob?.enteredOn, DateTime(2022, 9));
  });
}
