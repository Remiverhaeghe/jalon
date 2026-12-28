import 'dart:convert';

import '../logic/budget_alert.dart';
import '../logic/month_cap.dart';
import '../logic/papers.dart';
import '../logic/profiles.dart';
import '../logic/statement.dart';
import '../logic/statement_review.dart';
import '../logic/statement_watch.dart';
import '../logic/statement_text.dart';
import '../storage/pdf_text.dart';
import 'cap_reserve_store.dart';
import 'papers_controller.dart';
import 'todo_settle_apply.dart';
import 'settings_controller.dart';

/// Relevés rangés relus à l'ouverture : les plus récents seulement, pour ne pas ralentir le
/// démarrage.
const budgetRefreshMax = 6;

/// Recalcule à l'ouverture les alertes de budget et de repérage de l'accueil à partir des relevés
/// rangés, sans attendre qu'on ouvre l'écran Relevés. Les scans ne sont pas
/// relus par reconnaissance de texte (trop long), les dossiers chiffrés non plus. Rien du contenu
/// des relevés n'est journalisé.
Future<void> refreshBudgetAlerts({
  required PapersController pPapers,
  required SettingsController pSettings,
  PdfTextReader pPdfReader = readPdfText,
  DateTime? pNow,
}) async {
  final vBudgets = pSettings.statementBudgets;
  final vStore = pPapers.proofs;
  if (vStore == null) {
    return;
  }
  final vMerged = await storedStatementLines(pPapers: pPapers, pPdfReader: pPdfReader);
  if (vMerged.isEmpty) {
    return;
  }
  await settlePaidTodos(pPapers, vMerged);
  final vMonth = monthOf(
    vMerged.map((pLine) => pLine.date).reduce((pA, pB) => pA.isAfter(pB) ? pA : pB),
  );
  final vBase = vBudgets.isEmpty
      ? BudgetAlerts(month: vMonth, alerts: const [])
      : budgetAlertsOf(
          budgetStatuses(vMerged, vBudgets, vMonth, pOverrides: pSettings.statementRules),
          vMonth,
        );
  final vNow = pNow ?? DateTime.now();
  await pSettings.setRawSetting(
    monthCapKey,
    monthCapOf(
      vMerged,
      vNow,
      pOverrides: pSettings.statementRules,
      pReserveCents: pSettings.capReserveGoals
          ? capReserveCents(
              inView(pSettings.goals, pSettings.profileView, (pGoal) => pGoal.ownerId),
              vMerged,
              vNow,
              pOverrides: pSettings.statementRules,
            )
          : 0,
    )?.toJson(),
  );
  await pSettings.setBudgetAlerts(
    vBase.withWatch(
      watchAlerts(
        vMerged,
        vNow,
        pOverrides: pSettings.statementRules,
        pBalanceCents: pSettings.accountBalanceCents,
      ),
    ),
  );
}

/// Opérations des relevés rangés dans les dossiers, les [pMax] plus récents, fusionnées. Les scans
/// ne sont pas relus par reconnaissance de texte et les dossiers chiffrés non plus ; un relevé
/// illisible est écarté. Rien du contenu n'est journalisé.
Future<List<StatementLine>> storedStatementLines({
  required PapersController pPapers,
  int pMax = budgetRefreshMax,
  PdfTextReader pPdfReader = readPdfText,
}) async {
  final vStore = pPapers.proofs;
  if (vStore == null) {
    return const [];
  }
  final vStatements = <Paper>[
    for (final vFolder in pPapers.folders)
      for (final vPaper in pPapers.papersFor(vFolder.id))
        if (vPaper.kind == PaperKind.bankStatement && vPaper.proof != null) vPaper,
  ]..sort((pA, pB) => pB.period.compareTo(pA.period));
  final vFiles = <List<StatementLine>>[];
  for (final vPaper in vStatements.take(pMax)) {
    // Une pause entre deux relevés laisse l'écran respirer pendant la lecture des PDF
    await Future<void>.delayed(Duration.zero);
    final vBytes = await vStore.read(vPaper.proof!);
    if (vBytes == null) {
      continue;
    }
    final vIsPdf = isPdfBytes(vBytes);
    final String vText;
    try {
      vText = vIsPdf ? pPdfReader(vBytes) : utf8.decode(vBytes, allowMalformed: true);
    } on Object {
      continue;
    }
    final vLines = statementFromText(vText, pIsPdf: vIsPdf)?.lines;
    if (vLines != null && vLines.isNotEmpty) {
      vFiles.add(vLines);
    }
  }

  return mergeStatements(vFiles);
}
