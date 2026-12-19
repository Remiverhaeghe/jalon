import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/storage/pdf_ocr.dart';

void main() {
  late Directory vTemp;

  setUp(() => vTemp = Directory.systemTemp.createTempSync('jalon-ocr'));
  tearDown(() => vTemp.deleteSync(recursive: true));

  Future<List<Uint8List>> pages(Uint8List pPdf, {int pMaxPages = 1}) async => [
    Uint8List.fromList([1]),
    Uint8List.fromList([2]),
    Uint8List.fromList([3]),
  ];

  test('chaque page est lue puis son image effacée', () async {
    final vSeen = <String>[];
    final vText = await ocrPdfPages(
      Uint8List(3),
      pRasterizer: pages,
      pRecognizer: (pPath) async {
        vSeen.add(pPath);
        expect(File(pPath).existsSync(), isTrue);

        return pPath.contains('-1-') ? '   ' : 'page ${vSeen.length}';
      },
      pTemp: vTemp,
    );

    expect(vText, 'page 1\npage 3');
    expect(vSeen, hasLength(3));
    expect(vTemp.listSync(), isEmpty);
  });

  test('rien de lisible donne null', () async {
    expect(
      await ocrPdfPages(
        Uint8List(3),
        pRasterizer: pages,
        pRecognizer: (_) async => null,
        pTemp: vTemp,
      ),
      isNull,
    );
  });

  test('un échec de dessin donne null au lieu de lever', () async {
    expect(
      await ocrPdfPages(
        Uint8List(3),
        pRasterizer: (_, {pMaxPages = 1}) async => throw StateError('pdf cassé'),
        pRecognizer: (_) async => 'x',
        pTemp: vTemp,
      ),
      isNull,
    );
  });
}
