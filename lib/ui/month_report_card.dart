import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/month_lights.dart';
import '../logic/month_report.dart';

/// Le bilan du dernier mois en quatre pastilles : ce qui reste (avec son feu), l'écart des
/// dépenses avec le mois d'avant, ce qui est mis de côté, les prix d'abonnement qui ont bougé.
class MonthReportCard extends StatelessWidget {
  const MonthReportCard({super.key, required this.report});

  final MonthReport report;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vScheme = Theme.of(pContext).colorScheme;
    final vFlow = report.flow;
    final vChange = report.spentChangePercent;
    final vLightColor = switch (report.light) {
      MonthLight.good => Colors.green.shade400,
      MonthLight.watch => Colors.amber.shade600,
      MonthLight.bad => vScheme.error,
      null => vScheme.outline,
    };

    return Card(
      key: const Key('month-report'),
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.event_note_outlined),
                const SizedBox(width: 8),
                Text(
                  DateFormat.yMMMM(vLocale).format(report.month),
                  style: Theme.of(pContext).textTheme.titleSmall,
                ),
              ],
            ),
            Wrap(
              children: [
                _Pill(
                  key: const Key('month-report-left'),
                  icon: Icons.circle,
                  color: vLightColor,
                  value: formatMoney(vFlow.leftCents, pLanguage: vLanguage),
                  label: vTexts.monthReportLeft,
                ),
                _Pill(
                  key: const Key('month-report-spent'),
                  icon: vChange == null || vChange <= 0 ? Icons.trending_down : Icons.trending_up,
                  color: vChange != null && vChange > 0 ? vScheme.error : Colors.green.shade400,
                  value: vChange == null ? '—' : '${vChange > 0 ? '+' : ''}$vChange %',
                  label: vTexts.monthReportSpent(
                    formatMoney(vFlow.spentCents, pLanguage: vLanguage),
                  ),
                ),
                _Pill(
                  key: const Key('month-report-saved'),
                  icon: Icons.savings_outlined,
                  color: vScheme.primary,
                  value: vFlow.savedPercent == null ? '—' : '${vFlow.savedPercent} %',
                  label: vTexts.monthReportSaved,
                ),
                _Pill(
                  key: const Key('month-report-prices'),
                  icon: Icons.price_change_outlined,
                  color: report.priceChanges.isEmpty
                      ? Colors.green.shade400
                      : Colors.amber.shade600,
                  value: '${report.priceChanges.length}',
                  label: vTexts.monthReportPrices,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Une pastille du bilan : une icône colorée, le chiffre en gros, le mot dessous.
class _Pill extends StatelessWidget {
  const _Pill({
    super.key,
    required this.icon,
    required this.color,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String value;
  final String label;

  @override
  Widget build(BuildContext pContext) => SizedBox(
    width: 150,
    child: ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(icon, color: color),
      title: Text(value, style: Theme.of(pContext).textTheme.titleMedium),
      subtitle: Text(label),
    ),
  );
}
