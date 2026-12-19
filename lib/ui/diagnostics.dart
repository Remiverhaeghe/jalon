import '../logic/activity_log.dart';
import '../logic/self_test.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/pdf_text.dart';
import '../storage/self_test_pdf.dart';
import 'activity_screen.dart';

/// Lignes d'état des données (des nombres seulement, jamais un nom ni un montant) pour le rapport
/// de problème.
List<String> reportFacts(
  ItemsController pItems,
  PapersController? pPapers,
  SettingsController? pSettings,
) => [
  'éléments : ${pItems.allItems.length}',
  if (pPapers != null) ...[
    'dossiers : ${pPapers.data.folders.length}',
    'papiers : ${pPapers.data.papers.length}',
  ],
  if (pSettings != null) 'réglages écrits : ${pSettings.savedKeys.join(', ')}',
];

/// Vérifications de « Tout tester » : données, lecteur de PDF, journal, photos.
List<SelfCheck> selfChecks(ItemsController pItems, PapersController? pPapers) => [
  SelfCheck('data', () async => '${pItems.allItems.length}'),
  SelfCheck('pdf', () async {
    final vText = readPdfText(buildSelfTestPdf());
    if (!vText.contains('Jalon')) {
      throw StateError('lecture');
    }

    return '${vText.length}';
  }),
  SelfCheck('journal', () async {
    final vBefore = ActivityLog.current.entries().length;
    noteActivity('test', 'vérification du journal');
    if (ActivityLog.current.entries().length < vBefore) {
      throw StateError('journal');
    }

    return '${ActivityLog.current.entries().length}';
  }),
  SelfCheck('photos', () async {
    if (pPapers?.proofs == null) {
      throw StateError('photos');
    }

    return 'ok';
  }),
];
