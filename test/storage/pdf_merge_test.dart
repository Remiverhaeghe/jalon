import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/storage/pdf_merge.dart';
import 'package:jalon/storage/self_test_pdf.dart';
import 'package:syncfusion_flutter_pdf/pdf.dart';

int _pages(Uint8List pBytes) {
  final vDocument = PdfDocument(inputBytes: pBytes);
  final rCount = vDocument.pages.count;
  vDocument.dispose();

  return rCount;
}

void main() {
  test('deux PDF d\'une page donnent un PDF de deux pages', () async {
    final vMerged = await mergePdfs([buildSelfTestPdf(), buildSelfTestPdf()]);

    expect(vMerged, isNotNull);
    expect(_pages(vMerged!), 2);
  });

  test('un fichier illisible est laissé de côté, les autres sont repris', () async {
    final vMerged = await mergePdfs([
      Uint8List.fromList([1, 2, 3]),
      buildSelfTestPdf(),
    ]);

    expect(_pages(vMerged!), 1);
  });

  test('rien de lisible : pas de PDF', () async {
    expect(
      await mergePdfs([
        Uint8List.fromList([9, 9]),
      ]),
      isNull,
    );
    expect(await mergePdfs(const []), isNull);
  });
}
