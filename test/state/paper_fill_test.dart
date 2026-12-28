import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/paper_reader.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/state/paper_fill.dart';
import 'package:jalon/state/settings_controller.dart';
import 'package:jalon/storage/settings_store.dart';

const _folders = [PaperFolder(id: 'f', name: 'Marc Fictif', ownerId: 'marc')];

const _slipText = '''
BULLETIN DE SALAIRE
Période : Novembre 2026
          Salaire de base           151.67    12.3456    1 872.34
''';

Paper _paper(PaperKind pKind) =>
    Paper(id: 'p', folderId: 'f', kind: pKind, period: DateTime(2026, 11), proof: 'a.pdf');

Future<SettingsController> _settings() async {
  final vSettings = SettingsController(MemorySettingsStore());
  await vSettings.load();

  return vSettings;
}

void main() {
  test('un bulletin rangé va au contrôle des bulletins du profil du dossier', () async {
    final vSettings = await _settings();

    final vDone = await fillFromPaper(
      pSettings: vSettings,
      pPaper: _paper(PaperKind.payslip),
      pReading: readPaper(_slipText, _folders),
      pFolders: _folders,
    );

    expect(vDone, {PaperFill.payslip});
    final vSlip = vSettings.payslips.single;
    expect(vSlip.period, DateTime(2026, 11));
    expect(vSlip.ownerId, 'marc');
    expect(vSlip.baseCents, 187234);
  });

  test('un bulletin déjà là pour le mois est remplacé, pas doublé', () async {
    final vSettings = await _settings();
    for (var vTurn = 0; vTurn < 2; vTurn++) {
      await fillFromPaper(
        pSettings: vSettings,
        pPaper: _paper(PaperKind.payslip),
        pReading: readPaper(_slipText, _folders),
        pFolders: _folders,
      );
    }

    expect(vSettings.payslips, hasLength(1));
  });

  test('un papier rangé dans une autre sorte ne remplit rien', () async {
    final vSettings = await _settings();

    final vDone = await fillFromPaper(
      pSettings: vSettings,
      pPaper: _paper(PaperKind.other),
      pReading: readPaper(_slipText, _folders),
      pFolders: _folders,
    );

    expect(vDone, isEmpty);
    expect(vSettings.payslips, isEmpty);
  });

  test('un dossier inconnu range le bulletin chez « moi »', () async {
    final vSettings = await _settings();

    await fillFromPaper(
      pSettings: vSettings,
      pPaper: _paper(PaperKind.payslip),
      pReading: readPaper(_slipText, _folders),
      pFolders: const [],
    );

    expect(vSettings.payslips.single.ownerId, '');
  });
}
