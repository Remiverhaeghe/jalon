import 'dart:convert';

import '../logic/activity_log.dart';
import '../logic/backup.dart';
import '../logic/self_test.dart';
import '../state/backup_data.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/pdf_text.dart';
import '../storage/self_test_pdf.dart';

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

/// Vérifications de « Tout tester » : données, lecteur de PDF, journal, relecture de la sauvegarde,
/// photos.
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
  SelfCheck('restore', () async {
    final vClear = await buildBackupClear(pItems: pItems, pPapers: pPapers);
    final vJson = jsonDecode(vClear);
    final vBack = vJson is Map<String, Object?> && vJson['items'] is String
        ? importBackup(vJson['items']! as String)
        : null;
    if (vBack == null || vBack.length != pItems.allItems.length) {
      throw StateError('restauration');
    }

    return '${vBack.length}';
  }),
  SelfCheck('photos', () async {
    if (pPapers?.proofs == null) {
      throw StateError('photos');
    }

    return 'ok';
  }),
];
