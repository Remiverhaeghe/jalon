import 'dart:convert';

import 'statement.dart';

/// Les lignes d'un relevé en texte JSON, prêtes à être chiffrées (`sealText`) pour passer du PC
/// au téléphone : le fichier ne contient que ce qui a été lu, jamais le PDF ni le CSV d'origine.
String packStatement(Iterable<StatementLine> pLines) => jsonEncode({
  'app': 'jalon-releves',
  'v': 1,
  'lines': [for (final vLine in pLines) vLine.toJson()],
});

/// Relit un dossier écrit par [packStatement] ; null quand le texte n'en est pas un.
List<StatementLine>? unpackStatement(String pText) {
  try {
    final vJson = jsonDecode(pText);
    if (vJson is! Map<String, Object?> || vJson['app'] != 'jalon-releves') {
      return null;
    }
    final vLines = vJson['lines'];
    if (vLines is! List<Object?>) {
      return null;
    }

    return vLines.map(StatementLine.fromJson).whereType<StatementLine>().toList();
  } on FormatException {
    return null;
  }
}
