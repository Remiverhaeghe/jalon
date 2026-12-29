import 'dart:typed_data';

import '../logic/eml_reader.dart';
import '../logic/proof_kind.dart';
import '../logic/text_pdf.dart';

/// Les fichiers à ranger pour un courriel enregistré : ses pièces jointes (PDF, JPEG, PNG) quand il
/// en a, car le message n'est alors que le transport ; sinon le texte du message, écrit en PDF pour
/// se lire, se chercher et s'ouvrir comme n'importe quel papier.
Future<List<Uint8List>> filesOfEml(Uint8List pBytes) async {
  final vMail = parseEml(pBytes);
  final vFiles = [
    for (final vOne in vMail.attachments)
      if (proofExtensionOf(vOne.bytes) != null) vOne.bytes,
  ];
  if (vFiles.isNotEmpty) {
    return vFiles;
  }
  if (vMail.body.isEmpty) {
    return const [];
  }

  return [
    await buildTextPdf(vMail.subject.isEmpty ? 'Courriel' : vMail.subject, [
      if (vMail.from.isNotEmpty) vMail.from,
      if (vMail.date.isNotEmpty) vMail.date,
      '',
      ...vMail.body.split('\n'),
    ]),
  ];
}
