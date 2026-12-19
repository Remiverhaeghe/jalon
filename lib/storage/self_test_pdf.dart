import 'dart:typed_data';

import 'package:syncfusion_flutter_pdf/pdf.dart';

/// Texte du PDF d'essai du test de lecture.
const selfTestPdfText = 'Jalon releve de compte essai';

/// Un PDF d'une page qui ne contient que [selfTestPdfText], fabriqué sur place : il sert à vérifier
/// que le lecteur de PDF de l'appli sait relire un texte.
Uint8List buildSelfTestPdf() {
  final vDocument = PdfDocument();
  try {
    vDocument.pages.add().graphics.drawString(
      selfTestPdfText,
      PdfStandardFont(PdfFontFamily.helvetica, 12),
    );

    return Uint8List.fromList(vDocument.saveSync());
  } finally {
    vDocument.dispose();
  }
}
