import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/paper_reader.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/tax_notice.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/state/tax_history_store.dart';
import 'package:jalon/state/tax_notice_settings.dart';
import 'package:jalon/state/tax_sheet_apply.dart';
import 'package:jalon/storage/settings_store.dart';

const _sheet = '''
Impôt et prélèvements sociaux sur les revenus de 2025
Revenu imposable............................................... 32400
Total de l'impôt sur le revenu net........................... 2150
Revenu fiscal de référence 12.............................. 34800
''';

Future<SettingsController> _settings() async {
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();

  return vSettings;
}

void main() {
  test('un avis lu remplit le suivi et le revenu de référence', () async {
    final vSettings = await _settings();

    final vDone = await applyTaxSheet(vSettings, readTaxSheet(_sheet));

    expect(vDone, isTrue);
    final vNotice = vSettings.taxNotices.single;
    expect(vNotice.year, 2025);
    expect(vNotice.incomeCents, 3240000);
    expect(vNotice.taxCents, 215000);
    expect(vSettings.taxIncomeCents, 3480000);
  });

  test('les parts déjà notées restent', () async {
    final vSettings = await _settings();
    await vSettings.setTaxNotice(pIncomeCents: 100, pParts: 2.5);

    await applyTaxSheet(vSettings, readTaxSheet(_sheet));

    expect(vSettings.taxParts, 2.5);
  });

  test('un avis plus ancien ne remplace pas le revenu de référence du plus récent', () async {
    final vSettings = await _settings();
    await applyTaxSheet(vSettings, readTaxSheet(_sheet));

    await applyTaxSheet(
      vSettings,
      readTaxSheet(_sheet.replaceAll('2025', '2024').replaceAll('34800', '30000')),
    );

    expect(vSettings.taxNotices.map((pNotice) => pNotice.year), [2024, 2025]);
    expect(vSettings.taxIncomeCents, 3480000);
  });

  test('un avis sans année ni impôt ne reprend que le revenu de référence', () async {
    final vSettings = await _settings();

    final vDone = await applyTaxSheet(
      vSettings,
      readTaxSheet('Revenu fiscal de référence 3 ........ 34800'),
    );

    expect(vDone, isTrue);
    expect(vSettings.taxNotices, isEmpty);
    expect(vSettings.taxIncomeCents, 3480000);
  });

  test('un avis sans rien d\'utile ne change rien', () async {
    final vSettings = await _settings();

    final vDone = await applyTaxSheet(vSettings, readTaxSheet('Facture de décembre'));

    expect(vDone, isFalse);
    expect(vSettings.taxNotices, isEmpty);
    expect(vSettings.taxIncomeCents, 0);
  });

  test('le papier lu garde ce que dit l\'avis', () {
    final vReading = readPaper(_sheet, const <PaperFolder>[]);

    expect(vReading.tax?.year, 2025);
    expect(readPaper('Facture de décembre', const <PaperFolder>[]).tax, isNull);
  });
}
