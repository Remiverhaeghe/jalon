import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/ui/pdf_viewer_screen.dart';

import '../support/localized.dart';

final _onePixelPng = Uint8List.fromList(
  base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
  ),
);

double _scale(WidgetTester pTester) => pTester
    .widget<InteractiveViewer>(find.byType(InteractiveViewer))
    .transformationController!
    .value
    .getMaxScaleOnAxis();

void main() {
  Future<void> open(WidgetTester pTester) async {
    pTester.view.physicalSize = const Size(800, 1600);
    pTester.view.devicePixelRatio = 1;
    addTearDown(pTester.view.reset);
    await pTester.pumpWidget(
      localized(
        PdfViewerScreen(
          bytes: Uint8List(0),
          onShare: () async {},
          rasterize: (pPdf, {int pMaxPages = 4}) async => [_onePixelPng, _onePixelPng],
        ),
      ),
    );
    await pTester.pumpAndSettle();
  }

  testWidgets('les boutons agrandissent puis réduisent la page, sans passer sous la page entière', (
    pTester,
  ) async {
    await open(pTester);

    expect(_scale(pTester), 1);

    await pTester.tap(find.byKey(const Key('pdf-zoom-in')));
    await pTester.pump();
    await pTester.tap(find.byKey(const Key('pdf-zoom-in')));
    await pTester.pump();

    expect(_scale(pTester), closeTo(2.56, 0.01));

    for (var vAt = 0; vAt < 5; vAt++) {
      await pTester.tap(find.byKey(const Key('pdf-zoom-out')));
      await pTester.pump();
    }

    expect(_scale(pTester), 1);
  });

  testWidgets('le double toucher agrandit, puis revient à la page entière', (pTester) async {
    await open(pTester);

    await pTester.tapAt(const Offset(400, 600));
    await pTester.pump(const Duration(milliseconds: 50));
    await pTester.tapAt(const Offset(400, 600));
    await pTester.pumpAndSettle();

    expect(_scale(pTester), 2.5);

    await pTester.tapAt(const Offset(400, 600));
    await pTester.pump(const Duration(milliseconds: 50));
    await pTester.tapAt(const Offset(400, 600));
    await pTester.pumpAndSettle();

    expect(_scale(pTester), 1);
  });
}
