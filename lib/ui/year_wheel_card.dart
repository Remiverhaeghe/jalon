import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/year_wheel.dart';
import 'theme.dart';

/// Roue de l'année en tête de l'écran Analyses : la part déjà payée en couleur, le reste à venir
/// en gris, et au centre ce qu'il reste à payer. Un toucher ouvre le budget de l'année.
class YearWheelCard extends StatelessWidget {
  const YearWheelCard({super.key, required this.wheel, required this.onTap, this.onShare});

  final YearWheel wheel;
  final VoidCallback onTap;

  /// Exporte la roue en PDF ; sans lui, pas de bouton.
  final VoidCallback? onShare;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);

    return Stack(
      children: [
        _wheel(pContext, vTexts, vColors),
        if (onShare != null)
          Positioned(
            top: 4,
            right: 8,
            child: IconButton(
              key: const Key('year-wheel-share'),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              tooltip: vTexts.yearWheelShare,
              onPressed: onShare,
            ),
          ),
      ],
    );
  }

  Widget _wheel(BuildContext pContext, AppLocalizations vTexts, JalonColors vColors) {
    return Semantics(
      label:
          '${vTexts.yearBudgetTitle} : ${formatMoney(wheel.comingCents, pLanguage: vTexts.localeName)}',
      button: true,
      child: InkWell(
        key: const Key('year-wheel'),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Center(
            child: SizedBox(
              width: 200,
              height: 200,
              child: CustomPaint(
                painter: _YearWheelPainter(
                  fraction: wheel.paidFraction,
                  paid: vColors.subscription,
                  track: vColors.track,
                ),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        formatMoney(wheel.comingCents, pLanguage: vTexts.localeName),
                        key: const Key('year-wheel-coming'),
                        style: Theme.of(pContext).textTheme.headlineSmall,
                      ),
                      Text(
                        vTexts.yearBudgetTitle,
                        style: Theme.of(
                          pContext,
                        ).textTheme.bodySmall?.copyWith(color: vColors.muted),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _YearWheelPainter extends CustomPainter {
  const _YearWheelPainter({required this.fraction, required this.paid, required this.track});

  final double fraction;
  final Color paid;
  final Color track;

  @override
  void paint(Canvas pCanvas, Size pSize) {
    const vStroke = 18.0;
    final vRect = Rect.fromCircle(
      center: pSize.center(Offset.zero),
      radius: (pSize.shortestSide - vStroke) / 2,
    );
    final vPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = vStroke
      ..strokeCap = StrokeCap.round;
    pCanvas.drawArc(vRect, 0, 2 * math.pi, false, vPaint..color = track);
    if (fraction > 0) {
      pCanvas.drawArc(vRect, -math.pi / 2, 2 * math.pi * fraction, false, vPaint..color = paid);
    }
  }

  @override
  bool shouldRepaint(_YearWheelPainter pOld) =>
      pOld.fraction != fraction || pOld.paid != paid || pOld.track != track;
}
