import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/payslip_job.dart';
import 'package:jalon/state/job_store.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';
import 'package:jalon/ui/job_edit_dialog.dart';
import 'package:jalon/ui/payslips_screen.dart';

import '../support/localized.dart';

/// Écrit dans un champ à liste sans l'ouvrir : le menu ouvert capterait la frappe et les touchers.
Future<void> _fill(WidgetTester pTester, String pKey, String pText) async {
  pTester.widget<DropdownMenu<String>>(find.byKey(Key(pKey))).controller!.text = pText;
  await pTester.pumpAndSettle();
}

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
    await _fill(pTester, 'job-edit-convention', 'Syntec');
    await _fill(pTester, 'job-edit-coefficient', '170');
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

  Future<SettingsController> openEdit(WidgetTester pTester, JobFacts pJob) async {
    final vSettings = SettingsController(
      MemorySettingsStore({
        'jobs': {'': pJob.toJson()},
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

    return vSettings;
  }

  testWidgets('Syntec : le coefficient se choisit dans la grille, avec sa position', (
    pTester,
  ) async {
    await openEdit(pTester, JobFacts(asOf: DateTime(2026, 3), convention: 'Syntec (1486)'));

    await pTester.tap(find.byKey(const Key('job-edit-coefficient')));
    await pTester.pumpAndSettle();

    expect(find.textContaining('Cadre · Position'), findsWidgets);
  });

  testWidgets('changer de convention vide le niveau qui ne va plus et propose les groupes', (
    pTester,
  ) async {
    await openEdit(
      pTester,
      JobFacts(asOf: DateTime(2026, 3), convention: 'Syntec (1486)', coefficient: '170'),
    );
    DropdownMenu<String> level() =>
        pTester.widget<DropdownMenu<String>>(find.byKey(const Key('job-edit-coefficient')));
    expect(level().controller!.text, '170');

    await _fill(pTester, 'job-edit-convention', 'Métallurgie (3248)');

    expect(level().controller!.text, '');
    await pTester.tap(find.byKey(const Key('job-edit-coefficient')));
    await pTester.pumpAndSettle();
    expect(find.text('Groupe C'), findsWidgets);
  });

  testWidgets('une convention sans liste laisse écrire le coefficient', (pTester) async {
    await openEdit(pTester, JobFacts(asOf: DateTime(2026, 3), convention: 'Commerce de gros'));

    expect(find.byType(DropdownMenu<String>), findsNWidgets(2));
    expect(pTester.widget(find.byKey(const Key('job-edit-coefficient'))), isA<TextField>());
  });
}
