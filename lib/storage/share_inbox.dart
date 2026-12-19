import 'dart:io';
import 'dart:typed_data';

import '../logic/activity_log.dart';
import '../logic/shared_payload.dart';
import 'pdf_ocr.dart';
import 'pdf_text.dart';
import 'text_recognizer.dart';

/// Boîte où le téléphone dépose ce qu'une autre appli partage avec Jalon.
abstract class ShareInbox {
  /// Rend le partage en attente et le retire de la boîte ; null quand il n'y en a pas.
  Future<SharedPayload?> take();
}

/// Boîte dans un dossier de l'appli (`en-attente.json` et le fichier copié).
class FileShareInbox implements ShareInbox {
  FileShareInbox(this.folder);

  final Directory folder;

  @override
  Future<SharedPayload?> take() async {
    final vNote = File('${folder.path}/en-attente.json');
    if (!vNote.existsSync()) {
      return null;
    }
    try {
      return SharedPayload.parse(await vNote.readAsString());
    } on FileSystemException catch (pError) {
      noteActivity('partage', 'Partage illisible : ${pError.runtimeType}', pLevel: LogLevel.error);

      return null;
    } finally {
      try {
        await vNote.delete();
      } on FileSystemException {
        // Une note qui reste sera reprise à la prochaine ouverture
      }
    }
  }
}

/// Texte d'un partage : le texte lui-même, ou celui du PDF (relu par reconnaissance de texte si le
/// PDF est un scan) ou de l'image ; le fichier copié est effacé après la lecture.
Future<String?> readSharedText(
  SharedPayload pPayload, {
  PdfTextReader pPdfReader = readPdfText,
  PdfOcrReader pOcr = ocrPdfPages,
  TextRecognizerFn pRecognizer = recognizeSystemText,
}) async {
  if (pPayload.kind == SharedKind.text) {
    return pPayload.text;
  }
  final vFile = File(pPayload.path ?? '');
  try {
    if (!vFile.existsSync()) {
      return null;
    }
    if (pPayload.kind == SharedKind.image) {
      return await pRecognizer(vFile.path);
    }
    final Uint8List vBytes = await vFile.readAsBytes();
    final vText = pPdfReader(vBytes).trim();

    return vText.isEmpty ? await pOcr(vBytes) : vText;
  } on Object catch (pError) {
    noteActivity(
      'partage',
      'Lecture du partage impossible : ${pError.runtimeType}',
      pLevel: LogLevel.error,
    );

    return null;
  } finally {
    if (vFile.existsSync()) {
      await vFile.delete();
    }
  }
}
