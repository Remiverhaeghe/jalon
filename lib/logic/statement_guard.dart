/// Garde-fous avant de lire un fichier comme un relevé : un fichier énorme ou binaire lu comme du
/// texte fige l'appli, et un document qui n'est pas un relevé (bulletin, facture) ne doit pas
/// laisser d'alerte dans le journal.
library;

import 'dart:typed_data';

/// Au-delà, aucun fichier n'est lu (un relevé PDF, même scanné, reste très en dessous).
const maxStatementBytes = 60 * 1024 * 1024;

/// Au-delà, un fichier lu comme du texte n'est plus un relevé CSV.
const maxStatementTextBytes = 5 * 1024 * 1024;

/// Combien d'octets du début on regarde pour savoir si c'est du texte.
const statementSniffBytes = 4096;

/// Vrai quand les octets commencent par « %PDF ».
bool isPdfBytes(Uint8List pBytes) =>
    pBytes.length > 4 &&
    pBytes[0] == 0x25 &&
    pBytes[1] == 0x50 &&
    pBytes[2] == 0x44 &&
    pBytes[3] == 0x46;

enum FileVerdict { ok, tooBig, notText }

/// Le verdict avant lecture. Un PDF n'est jugé que sur sa taille ; le reste doit être
/// du texte de taille raisonnable.
FileVerdict checkStatementFile(Uint8List pBytes, {required bool pIsPdf}) {
  if (pBytes.length > maxStatementBytes) {
    return FileVerdict.tooBig;
  }
  if (pIsPdf) {
    return FileVerdict.ok;
  }
  if (pBytes.length > maxStatementTextBytes) {
    return FileVerdict.tooBig;
  }
  final vEnd = pBytes.length < statementSniffBytes ? pBytes.length : statementSniffBytes;
  var vOdd = 0;
  for (var vAt = 0; vAt < vEnd; vAt++) {
    final vByte = pBytes[vAt];
    if (vByte == 0 || (vByte < 9) || (vByte > 13 && vByte < 32)) {
      vOdd++;
    }
  }

  return vEnd > 0 && vOdd * 100 > vEnd * 2 ? FileVerdict.notText : FileVerdict.ok;
}

final _dated = RegExp(r'\d{1,2}[/.\-]\d{1,2}[/.\-]\d{2,4}');

/// Vrai quand un texte n'a presque aucune ligne à date : ce n'est pas un relevé (un bulletin, une
/// facture), inutile de décrire sa forme comme une alerte.
bool looksUnlikeStatement(String pText) {
  final vRows = pText.split(RegExp(r'\r?\n')).where((pRow) => pRow.trim().isNotEmpty).toList();
  if (vRows.isEmpty) {
    return true;
  }
  final vDated = vRows.where(_dated.hasMatch).length;

  return vDated * 20 < vRows.length;
}
