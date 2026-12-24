/// Lecture d'un relevé à partir de son texte, sans écran : la même chaîne que l'écran Relevés
/// (mise en page, CSV, lecteurs par banque), pour recalculer les alertes de budget à l'ouverture.
library;

import 'secret_box.dart';
import 'statement.dart';
import 'statement_pdf.dart';
import 'statement_read.dart';

/// Vrai quand [pBytes] commence par l'en-tête d'un PDF.
bool isPdfBytes(List<int> pBytes) =>
    pBytes.length > 4 &&
    pBytes[0] == 0x25 &&
    pBytes[1] == 0x50 &&
    pBytes[2] == 0x44 &&
    pBytes[3] == 0x46;

/// Les opérations d'un relevé lu en texte, null pour un dossier chiffré (qui demande un mot de
/// passe, donc jamais lu en silence).
StatementImport? statementFromText(String pText, {required bool pIsPdf}) {
  if (isSealed(pText)) {
    return null;
  }
  final vLayout = isLayoutStatement(pText);
  var rImport = vLayout ? parseLayoutStatement(pText) : parseStatementCsv(pText);
  if (vLayout || pIsPdf) {
    final vRead = readPdfStatement(pText);
    if (vRead.statement.lines.isNotEmpty || vLayout) {
      rImport = vRead.statement;
    }
  }

  return rImport;
}
