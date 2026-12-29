import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/ui/paper_category_text.dart';

void main() {
  final vTexts = lookupAppLocalizations(const Locale('fr'));

  Paper paper(PaperKind pKind, DateTime pPeriod, String pProof) =>
      Paper(id: 'p', folderId: 'f', kind: pKind, period: pPeriod, proof: pProof);

  test('un papier mensuel va dans sujet, sorte et année, sous un nom qui dit le mois', () {
    final vPaper = paper(PaperKind.payslip, DateTime(2026, 4), 'a1.PDF');

    final vFolders = paperFolders(vTexts, vPaper);

    expect(vFolders, hasLength(3));
    expect(vFolders.first, 'Travail');
    expect(vFolders.last, '2026');
    expect(paperFileName(vTexts, vPaper), endsWith('2026-04.pdf'));
  });

  test('un papier annuel n\'a pas de dossier d\'année, une photo garde son extension', () {
    final vPaper = paper(PaperKind.taxNotice, DateTime(2026), 'a2.jpg');

    expect(paperFolders(vTexts, vPaper), hasLength(2));
    expect(paperFileName(vTexts, vPaper), endsWith('2026.jpg'));
  });

  test('aucun nom de dossier ne contient de séparateur', () {
    for (final vKind in PaperKind.values) {
      final vParts = [
        ...paperFolders(vTexts, paper(vKind, DateTime(2026, 4), 'x.pdf')),
        paperFileName(vTexts, paper(vKind, DateTime(2026, 4), 'x.pdf')),
      ];
      for (final vPart in vParts) {
        expect(vPart, isNotEmpty);
        expect(vPart, isNot(contains('/')));
        expect(vPart, isNot(contains('\\')));
      }
    }
  });
}
