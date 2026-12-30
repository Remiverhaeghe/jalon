import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/text_pdf.dart';
import 'package:jalon/storage/pdf_split.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

Future<Uint8List> _pdf(List<String> pPages) => buildTextPdf('Test', [
  for (final (vAt, vText) in pPages.indexed) ...[if (vAt > 0) pdfPageBreak, vText],
]);

int _pages(Uint8List pBytes) {
  final vDocument = PdfDocument(inputBytes: pBytes);
  final rCount = vDocument.pages.count;
  vDocument.dispose();

  return rCount;
}

String _text(Uint8List pBytes) {
  final vDocument = PdfDocument(inputBytes: pBytes);
  final rText = PdfTextExtractor(vDocument).extractText();
  vDocument.dispose();

  return rText;
}

Future<Map<int, String>> _noOcr(Uint8List pPdf, List<int> pPages) async => {};

void main() {
  test('un PDF de trois papiers donne trois PDF d\'une page chacun', () async {
    final vBytes = await _pdf([
      'Bulletin de paie novembre 2026',
      'Facture EDF electricite kWh',
      'Quittance de loyer novembre 2026',
    ]);

    final vParts = await splitGeneralPdf(vBytes, pOcr: _noOcr);

    expect(vParts, hasLength(3));
    expect(vParts.map(_pages), [1, 1, 1]);
    expect(_text(vParts[1]), contains('EDF'));
    expect(_text(vParts[2]), contains('Quittance'));
  });

  test('une page sans texte est lue par la reconnaissance et peut ouvrir un papier', () async {
    final vBytes = await _pdf(['Bulletin de paie novembre 2026', '']);
    List<int>? vAsked;

    final vParts = await splitGeneralPdf(
      vBytes,
      pOcr: (pPdf, pPages) async {
        vAsked = pPages;

        return {1: 'Facture EDF electricite kWh'};
      },
    );

    expect(vAsked, [1]);
    expect(vParts, hasLength(2));
  });

  test('un seul papier, un PDF d\'une page ou un PDF illisible restent entiers', () async {
    final vOne = await _pdf([
      'Bulletin de paie novembre 2026 page 1/2',
      'Cotisations salariales page 2/2',
    ]);
    final vSingle = await _pdf(['Facture EDF electricite kWh']);
    final vBroken = Uint8List.fromList([1, 2, 3]);

    expect(await splitGeneralPdf(vOne, pOcr: _noOcr), [vOne]);
    expect(await splitGeneralPdf(vSingle, pOcr: _noOcr), [vSingle]);
    expect(await splitGeneralPdf(vBroken, pOcr: _noOcr), [vBroken]);
  });
}
