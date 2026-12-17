import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/text_pdf.dart';

void main() {
  test('une ligne trop longue passe à la ligne sur les espaces', () {
    final vLines = wrapText('un deux trois quatre', pWidth: 9);

    expect(vLines, ['un deux', 'trois', 'quatre']);
  });

  test('le PDF de texte s\'écrit sur plusieurs pages si besoin', () async {
    final vBytes = await buildTextPdf('Titre', [
      '# Rubrique',
      for (var vIndex = 0; vIndex < 120; vIndex++) '- ligne $vIndex',
    ]);

    expect(vBytes.take(4), [0x25, 0x50, 0x44, 0x46]);
    expect(vBytes.length, greaterThan(1000));
  });

  test('un saut de page ouvre une nouvelle page', () async {
    final vOne = await buildTextPdf('Titre', const ['a', 'b']);
    final vTwo = await buildTextPdf('Titre', const ['a', pdfPageBreak, 'b']);

    // Une page de plus pèse plus lourd
    expect(vTwo.length, greaterThan(vOne.length));
  });
}
