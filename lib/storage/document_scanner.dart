import 'dart:developer' as developer;
import 'dart:io';

import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';

import 'proof_store.dart';
import '../logic/activity_log.dart';

/// Nombre de pages d'un même scan : assez pour un bulletin ou un contrat, sans fichier énorme.
const scanPageLimit = 10;

/// Scan d'un papier par le scanner de documents du téléphone (Android) : il cadre, recadre et
/// redresse chaque page, puis rend un PDF et l'image de chaque page. Le PDF est lu tout de suite
/// et son fichier effacé ; les images restent le temps d'en lire le texte. Null quand on renonce.
Future<PickedProof?> scanSystemDocument() async {
  final vScanner = DocumentScanner(
    options: DocumentScannerOptions(
      documentFormats: {DocumentFormat.pdf, DocumentFormat.jpeg},
      mode: ScannerMode.full,
      pageLimit: scanPageLimit,
      isGalleryImport: true,
    ),
  );
  try {
    final vResult = await vScanner.scanDocument();
    final vPdf = vResult.pdf;
    if (vPdf == null) {
      return null;
    }
    final vFile = File(scannedPath(vPdf.uri));
    final vBytes = await vFile.readAsBytes();
    try {
      await vFile.delete();
    } on FileSystemException catch (pError) {
      developer.log('PDF du scan non effacé : $pError', name: 'jalon.photos');
      noteActivity(
        'photos',
        'PDF du scan non effacé : ${pError.runtimeType}',
        pLevel: LogLevel.warning,
      );
    }

    final List<String>? vImages = vResult.images;

    return PickedProof(
      'pdf',
      () async => vBytes,
      pages: [for (final vImage in vImages ?? const <String>[]) scannedPath(vImage)],
    );
  } on Exception catch (pError) {
    // Scan annulé, ou scanner absent du téléphone (services Google manquants)
    developer.log('Scan non fait : $pError', name: 'jalon.photos');
    noteActivity('photos', 'Scan non fait : ${pError.runtimeType}', pLevel: LogLevel.error);

    return null;
  } finally {
    vScanner.close();
  }
}

/// Chemin d'un fichier rendu par le scanner, qu'il soit donné en `file://` ou en chemin simple.
String scannedPath(String pUri) => pUri.startsWith('file:') ? Uri.parse(pUri).toFilePath() : pUri;
