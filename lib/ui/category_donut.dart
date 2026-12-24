import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/category_shares.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import 'statements_sections.dart';

/// Couleur d'une famille de dépense, la même dans la roue et dans la légende.
Color categoryColor(StatementCategory pCategory) => const [
  Color(0xFF9E9E9E), // income (non dessinée)
  Color(0xFF5C9DF2), // housing
  Color(0xFFF2A65C), // bills
  Color(0xFF6BC48A), // groceries
  Color(0xFFB07CE8), // transport
  Color(0xFFE86F7B), // health
  Color(0xFFF2D35C), // leisure
  Color(0xFF4FC3C8), // shopping
  Color(0xFFC49A6B), // cash
  Color(0xFF8E9BAE), // savings (non dessinée)
  Color(0xFFD96BA8), // fees
  Color(0xFF7A7F87), // other
  Color(0xFFE8935C), // custom1
  Color(0xFF5CB8E8), // custom2
  Color(0xFFA6D95C), // custom3
  Color(0xFFE85C9A), // custom4
  Color(0xFF8C7CE8), // custom5
  Color(0xFF5CE8C0), // custom6
][pCategory.index];

class _DonutPainter extends CustomPainter {
  const _DonutPainter(this.shares, this.track);

  final List<CategoryShare> shares;
  final Color track;

  @override
  void paint(Canvas pCanvas, Size pSize) {
    const vStroke = 26.0;
    final vRect = Rect.fromCircle(
      center: pSize.center(Offset.zero),
      radius: (pSize.shortestSide - vStroke) / 2,
    );
    final vTotal = shares.fold(0, (pSum, pShare) => pSum + pShare.cents);
    final vPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = vStroke;
    pCanvas.drawArc(vRect, 0, 2 * math.pi, false, vPaint..color = track);
    var vStart = -math.pi / 2;
    for (final vShare in shares) {
      final vSweep = 2 * math.pi * vShare.cents / vTotal;
      // Un petit blanc entre deux parts pour qu'elles se distinguent
      pCanvas.drawArc(
        vRect,
        vStart,
        math.max(vSweep - 0.03, 0.01),
        false,
        vPaint..color = categoryColor(vShare.category),
      );
      vStart += vSweep;
    }
  }

  @override
  bool shouldRepaint(_DonutPainter pOld) => pOld.shares != shares || pOld.track != track;
}

/// La roue des dépenses par famille, le total au centre, et la légende chiffrée dessous ; un
/// choix entre le dernier mois et toute la période.
class CategoryDonut extends StatefulWidget {
  const CategoryDonut({super.key, required this.lines, required this.rules});

  final List<StatementLine> lines;
  final Map<String, StatementCategory> rules;

  @override
  State<CategoryDonut> createState() => _CategoryDonutState();
}

class _CategoryDonutState extends State<CategoryDonut> {
  var _wholePeriod = false;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vSpending = _wholePeriod
        ? periodSpending(widget.lines, pOverrides: widget.rules)
        : lastMonthSpending(widget.lines, pOverrides: widget.rules);
    final vShares = categoryShares(vSpending);
    if (vShares.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTotal = vShares.fold(0, (pSum, pShare) => pSum + pShare.cents);
    final vTheme = Theme.of(pContext);

    return Column(
      key: const Key('category-donut'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(vTexts.donutTitle, style: vTheme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              key: const Key('donut-month'),
              label: Text(vTexts.donutLastMonth),
              selected: !_wholePeriod,
              onSelected: (_) => setState(() => _wholePeriod = false),
            ),
            ChoiceChip(
              key: const Key('donut-period'),
              label: Text(vTexts.donutWholePeriod),
              selected: _wholePeriod,
              onSelected: (_) => setState(() => _wholePeriod = true),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Center(
          child: SizedBox(
            width: 200,
            height: 200,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size.square(200),
                  painter: _DonutPainter(vShares, vTheme.colorScheme.surfaceContainerHighest),
                ),
                Text(
                  formatMoney(vTotal, pLanguage: vLanguage),
                  key: const Key('donut-total'),
                  style: vTheme.textTheme.titleLarge,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final vShare in vShares)
          Padding(
            key: Key('donut-row-${vShare.category.name}'),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: categoryColor(vShare.category),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(StatementsSections.categoryName(vTexts, vShare.category))),
                Text('${formatMoney(vShare.cents, pLanguage: vLanguage)} · ${vShare.percent} %'),
              ],
            ),
          ),
      ],
    );
  }
}
