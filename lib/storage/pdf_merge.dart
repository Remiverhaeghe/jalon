import 'dart:typed_data';
import 'dart:ui' show Offset;

import 'package:syncfusion_flutter_pdf/pdf.dart';

import '../logic/activity_log.dart';

/// Réunit les PDF de [pFiles] en un seul, dans l'ordre. Un fichier qui n'est pas un PDF lisible
/// (une photo, un fichier abîmé) est laissé de côté ; rend null quand aucun n'a pu être repris.
Future<Uint8List?> mergePdfs(List<Uint8List> pFiles) async {
  final vOut = PdfDocument();
  vOut.pageSettings.margins.all = 0;
  var vPages = 0;
  var vSkipped = 0;
  try {
    for (final vFile in pFiles) {
      PdfDocument? vSource;
      try {
        vSource = PdfDocument(inputBytes: vFile);
        for (var vAt = 0; vAt < vSource.pages.count; vAt++) {
          final vPage = vSource.pages[vAt];
          vOut.pageSettings.size = vPage.size;
          vOut.pages.add().graphics.drawPdfTemplate(vPage.createTemplate(), Offset.zero);
          vPages++;
        }
      } on Object catch (pError) {
        vSkipped++;
        // Rien du contenu n'est journalisé : seulement le type d'erreur
        noteActivity(
          'export',
          'PDF écarté de la fusion : ${pError.runtimeType}',
          pLevel: LogLevel.warning,
        );
      } finally {
        vSource?.dispose();
      }
    }
    noteActivity('export', 'fusion : ${pFiles.length - vSkipped} PDF, $vPages pages');
    if (vPages == 0) {
      return null;
    }

    return Uint8List.fromList(await vOut.save());
  } finally {
    vOut.dispose();
  }
}
