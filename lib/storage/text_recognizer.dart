import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

/// Lit le texte d'une photo rangée à l'adresse [pPath] ; null quand rien n'est lisible.
typedef TextRecognizerFn = Future<String?> Function(String pPath);

/// Reconnaissance de texte de ML Kit (alphabet latin), faite sur le téléphone : le modèle est
/// embarqué dans l'appli, aucune image ne part sur Internet.
Future<String?> recognizeSystemText(String pPath) async {
  final vRecognizer = TextRecognizer();
  try {
    final vResult = await vRecognizer.processImage(InputImage.fromFilePath(pPath));

    return vResult.text.trim().isEmpty ? null : vResult.text;
  } finally {
    await vRecognizer.close();
  }
}
