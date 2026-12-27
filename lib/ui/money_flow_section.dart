import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/money_flow.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import 'figure_row.dart';
import 'statements_sections.dart';

const _palette = [
  Color(0xFFE69F00),
  Color(0xFF56B4E9),
  Color(0xFF009E73),
  Color(0xFFF0E442),
  Color(0xFF0072B2),
  Color(0xFFD55E00),
  Color(0xFFCC79A7),
  Color(0xFF8E8E93),
];

/// Couleur d'une famille : une palette lisible par tous, la même partout.
Color flowColor(StatementCategory pCategory) => _palette[pCategory.index % _palette.length];

/// « Où part l'argent » : une barre unique coupée en parts (familles, épargné, reste), la période au
/// choix (1, 3 ou 12 mois) et, au toucher d'une famille, ses plus gros commerçants.
class MoneyFlowSection extends StatefulWidget {
  const MoneyFlowSection({
    super.key,
    required this.lines,
    required this.overrides,
    this.initialSpan = 1,
  });

  final List<StatementLine> lines;
  final Map<String, StatementCategory> overrides;

  /// Période de départ, en mois : 1, 3 ou 12.
  final int initialSpan;

  @override
  State<MoneyFlowSection> createState() => _MoneyFlowSectionState();
}

class _MoneyFlowSectionState extends State<MoneyFlowSection> {
  static const _spans = [1, 3, 12];

  late int _span = widget.initialSpan;
  StatementCategory? _picked;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vFlow = moneyFlow(widget.lines, _span, pOverrides: widget.overrides);
    if (vFlow == null) {
      return const SizedBox.shrink();
    }
    final vMuted = Theme.of(pContext).colorScheme.outlineVariant;

    Color colorOf(FlowSlice pSlice) => switch (pSlice.kind) {
      FlowKind.saved => Theme.of(pContext).colorScheme.tertiary,
      FlowKind.left => vMuted,
      FlowKind.spending => flowColor(pSlice.category!),
    };
    String nameOf(FlowSlice pSlice) => switch (pSlice.kind) {
      FlowKind.saved => vTexts.flowSaved,
      FlowKind.left => vTexts.flowLeft,
      FlowKind.spending => StatementsSections.categoryName(vTexts, pSlice.category!),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(
          vTexts.flowTitle,
          key: const Key('flow-title'),
          style: Theme.of(pContext).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        SegmentedButton<int>(
          key: const Key('flow-span'),
          showSelectedIcon: false,
          segments: [
            for (final vMonths in _spans)
              ButtonSegment(
                value: vMonths,
                label: Text(vTexts.flowMonths(vMonths), key: Key('flow-span-$vMonths')),
              ),
          ],
          selected: {_span},
          onSelectionChanged: (pValue) => setState(() {
            _span = pValue.first;
            _picked = null;
          }),
        ),
        const SizedBox(height: 12),
        Semantics(
          label: vTexts.flowLabel(money(vFlow.incomeCents)),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              height: 28,
              child: Row(
                key: const Key('flow-bar'),
                children: [
                  for (final vSlice in vFlow.slices)
                    Expanded(
                      flex: vSlice.cents <= 0 ? 1 : vSlice.cents,
                      child: ColoredBox(color: colorOf(vSlice)),
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        for (final vSlice in vFlow.slices)
          InkWell(
            key: Key('flow-${vSlice.category?.name ?? vSlice.kind.name}'),
            onTap: vSlice.category == null
                ? null
                : () =>
                      setState(() => _picked = _picked == vSlice.category ? null : vSlice.category),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(color: colorOf(vSlice), shape: BoxShape.circle),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(nameOf(vSlice))),
                  Text(
                    '${vFlow.percentOf(vSlice)} %',
                    style: Theme.of(pContext).textTheme.bodySmall,
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 84,
                    child: Text(
                      money(vSlice.cents),
                      textAlign: TextAlign.end,
                      style: Theme.of(pContext).textTheme.titleSmall,
                    ),
                  ),
                ],
              ),
            ),
          ),
        if (_picked case final StatementCategory vCategory) ...[
          const SizedBox(height: 4),
          for (final vMerchant in topMerchants(
            widget.lines,
            vCategory,
            _span,
            pOverrides: widget.overrides,
          ))
            LineRow(
              key: Key('flow-merchant-${vMerchant.label}'),
              label: vMerchant.label,
              value: money(vMerchant.cents),
              hint: vTexts.sortCount(vMerchant.count),
            ),
        ],
      ],
    );
  }
}
