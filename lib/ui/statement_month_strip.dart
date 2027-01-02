import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/statement_months.dart';

/// La frise des mois des relevés : une pastille par mois, pleine quand un relevé est là, grise
/// quand il manque. On touche un ou plusieurs mois pour n'analyser qu'eux ; « Tout » les reprend tous.
class StatementMonthStrip extends StatelessWidget {
  const StatementMonthStrip({
    super.key,
    required this.months,
    required this.selected,
    required this.onChanged,
  });

  /// Les mois qui ont des lignes, du plus ancien au plus récent.
  final List<DateTime> months;
  final Set<DateTime> selected;
  final ValueChanged<Set<DateTime>> onChanged;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vFormat = DateFormat('MMM yy', Localizations.localeOf(pContext).toString());
    final vPresent = months.toSet();
    final vScheme = Theme.of(pContext).colorScheme;

    final vMissing = [
      for (final vMonth in monthsBetween(months.first, months.last))
        if (!vPresent.contains(vMonth)) vFormat.format(vMonth),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SingleChildScrollView(
            key: const Key('statements-months'),
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: FilterChip(
                    key: const Key('statements-month-all'),
                    avatar: const Icon(Icons.calendar_month_outlined, size: 18),
                    label: Text(vTexts.statementsMonthsAll),
                    selected: selected.isEmpty,
                    onSelected: (_) => onChanged(<DateTime>{}),
                  ),
                ),
                for (final vMonth in monthsBetween(months.first, months.last))
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: FilterChip(
                      key: Key('statements-month-${vMonth.year}-${vMonth.month}'),
                      label: Text(vFormat.format(vMonth)),
                      selected: selected.contains(vMonth),
                      showCheckmark: false,
                      selectedColor: vScheme.primaryContainer,
                      onSelected: vPresent.contains(vMonth)
                          ? (pOn) => onChanged(
                              pOn ? {...selected, vMonth} : ({...selected}..remove(vMonth)),
                            )
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          if (vMissing.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Row(
                key: const Key('statements-months-missing'),
                children: [
                  const Icon(Icons.warning_amber_rounded, size: 18),
                  const SizedBox(width: 6),
                  Expanded(child: Text(vTexts.statementsMonthsMissing(vMissing.join(', ')))),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
