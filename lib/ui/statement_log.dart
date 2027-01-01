import '../logic/activity_log.dart';
import '../l10n/gen/app_localizations.dart';
import '../logic/statement_guard.dart';
import '../logic/statement_shape.dart';

/// Note dans le journal la forme des lignes (jamais leur contenu) quand aucune opération n'est
/// lue : une alerte si le document devrait être un relevé, un simple détail sinon.
void noteStatementShapes(String pText, {required bool pNoLines, required bool pAlert}) {
  if (!pNoLines && !ActivityLog.detailed) {
    return;
  }
  for (final vShape in [...statementShape(pText), ...statementHeadShapes(pText)]) {
    if (pNoLines && pAlert) {
      noteActivity('releves', 'forme : $vShape', pLevel: LogLevel.warning);
    } else {
      noteDetail('releves', 'forme : $vShape');
    }
  }
}

/// Ce que l'écran dit d'un fichier refusé avant lecture.
String refusalText(AppLocalizations pTexts, FileVerdict pVerdict) =>
    pVerdict == FileVerdict.tooBig ? pTexts.statementsTooBig : pTexts.statementsNotText;
