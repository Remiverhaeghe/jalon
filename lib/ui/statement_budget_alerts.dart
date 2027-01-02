import '../logic/budget_alert.dart';
import '../logic/fire_and_log.dart';
import '../logic/statement.dart';
import '../logic/statement_review.dart';
import '../logic/statement_transfers.dart';
import '../state/settings_controller.dart';

/// Garde pour l'accueil les plafonds atteints le dernier mois lu des relevés rangés.
void publishStatementBudgetAlerts(
  SettingsController? pSettings,
  List<List<StatementLine>> pSources,
) {
  final vLines = splitTransfers(
    mergeStatements(pSources),
    pOverrides: pSettings?.statementRules ?? const {},
  ).kept;
  if (pSettings == null || vLines.isEmpty) {
    return;
  }
  final vMonth = monthOf(
    vLines.map((pLine) => pLine.date).reduce((pA, pB) => pA.isAfter(pB) ? pA : pB),
  );
  fireAndLog(
    'alertes de budget',
    pSettings.setBudgetAlerts(
      budgetAlertsOf(
        budgetStatuses(
          vLines,
          pSettings.statementBudgets,
          vMonth,
          pOverrides: pSettings.statementRules,
        ),
        vMonth,
      ),
    ),
  );
}
