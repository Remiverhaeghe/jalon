/// Lecture d'un relevé PDF : la banque est reconnue, puis chaque lecture connue (en mise en page,
/// à plat) essaie le texte et celle dont les soldes tombent le mieux est gardée. Une banque qui met
/// ses relevés en page autrement n'est ainsi jamais lue de travers sans qu'on le voie : le journal
/// dit la banque, la lecture retenue et ce que le contrôle des soldes en pense.
library;

import 'statement.dart';
import 'statement_bank.dart';
import 'statement_flat.dart';
import 'statement_pdf.dart';

/// Façon de lire un relevé.
enum StatementReader {
  layout('en mise en page'),
  flat('à plat');

  const StatementReader(this.label);

  final String label;
}

/// Ce qu'a donné la lecture d'un relevé PDF.
class StatementRead {
  const StatementRead({
    required this.bank,
    required this.reader,
    required this.statement,
    required this.checked,
    required this.failed,
    this.corrected = 0,
    this.unread = const [],
  });

  final StatementBank bank;
  final StatementReader reader;
  final StatementImport statement;
  final int checked;
  final int failed;

  /// Opérations dont le sens a été retourné d'après les soldes (lecture à plat).
  final int corrected;

  /// Formes des lignes à date que la lecture à plat n'a pas pu transformer en opération.
  final List<String> unread;
}

/// Note d'une lecture : sans erreur de solde, puis le plus de soldes contrôlés, puis le plus
/// d'opérations.
(int, int, int) _score(StatementRead pRead) => (
  pRead.statement.lines.isEmpty ? 0 : (pRead.failed == 0 ? 2 : 1),
  pRead.checked,
  pRead.statement.lines.length,
);

bool _better((int, int, int) pA, (int, int, int) pB) {
  if (pA.$1 != pB.$1) {
    return pA.$1 > pB.$1;
  }
  if (pA.$2 != pB.$2) {
    return pA.$2 > pB.$2;
  }

  return pA.$3 > pB.$3;
}

/// Lit [pText], le texte d'un relevé PDF. La lecture en mise en page passe la première : à égalité,
/// elle reste, car elle lit les colonnes Débit et Crédit sans rien deviner.
StatementRead readPdfStatement(String pText) {
  final vBank = detectBank(pText);
  final vReads = <StatementRead>[];
  if (isLayoutStatement(pText)) {
    final vCheck = checkLayoutBalances(pText);
    vReads.add(
      StatementRead(
        bank: vBank,
        reader: StatementReader.layout,
        statement: parseLayoutStatement(pText),
        checked: vCheck.checked,
        failed: vCheck.failed,
      ),
    );
  }
  final vFlat = parseFlatStatement(pText);
  vReads.add(
    StatementRead(
      bank: vBank,
      reader: StatementReader.flat,
      statement: vFlat.statement,
      checked: vFlat.checked,
      failed: vFlat.failed,
      corrected: vFlat.corrected,
      unread: vFlat.unread,
    ),
  );
  var vBest = vReads.first;
  for (final vRead in vReads.skip(1)) {
    if (_better(_score(vRead), _score(vBest))) {
      vBest = vRead;
    }
  }

  return vBest;
}
