import 'package:flutter/material.dart';

import 'theme.dart';

/// Marque de Jalon : la borne kilométrique à chapeau laiton et son « J ». Même dessin que l'icône
/// (`tool/dessiner_icone.py`) et que l'en-tête des PDF, dans un carré de 100 sur 100.
class BorneMark extends StatelessWidget {
  const BorneMark({super.key, this.size = 32});

  final double size;

  @override
  Widget build(BuildContext pContext) {
    final vColors = Theme.of(pContext).extension<JalonColors>() ?? JalonColors.night;

    return ExcludeSemantics(
      child: CustomPaint(
        size: Size.square(size),
        painter: BornePainter(
          stone: JalonColors.night.text,
          cap: vColors.subscription,
          letter: JalonColors.night.ground,
          base: vColors.upkeep,
        ),
      ),
    );
  }
}

/// Peint la borne : corps, chapeau, « J » et socle, aux mesures du carré de 100.
class BornePainter extends CustomPainter {
  const BornePainter({
    required this.stone,
    required this.cap,
    required this.letter,
    required this.base,
  });

  final Color stone;
  final Color cap;
  final Color letter;
  final Color base;

  @override
  void paint(Canvas pCanvas, Size pSize) {
    final vScale = pSize.shortestSide / 100;
    pCanvas.save();
    pCanvas.scale(vScale);
    final vDome = Rect.fromCircle(center: const Offset(50, 44), radius: 20);
    final vBody = Path()
      ..moveTo(30, 84)
      ..lineTo(30, 44)
      ..arcTo(vDome, 3.14159265, 3.14159265, false)
      ..lineTo(70, 84)
      ..close();
    pCanvas.drawPath(vBody, Paint()..color = stone);
    pCanvas.save();
    pCanvas.clipRect(const Rect.fromLTRB(0, 0, 100, 50));
    pCanvas.drawPath(vBody, Paint()..color = cap);
    pCanvas.restore();
    final vLetter = Paint()
      ..color = letter
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7
      ..strokeCap = StrokeCap.round;
    final vJ = Path()
      ..moveTo(57, 55)
      ..lineTo(57, 69)
      ..arcTo(Rect.fromCircle(center: const Offset(50, 69), radius: 7), 0, 3.14159265, false);
    pCanvas.drawPath(vJ, vLetter);
    pCanvas.drawRRect(
      RRect.fromLTRBR(22, 84, 78, 89, const Radius.circular(2)),
      Paint()..color = base,
    );
    pCanvas.restore();
  }

  @override
  bool shouldRepaint(BornePainter pOld) =>
      pOld.stone != stone || pOld.cap != cap || pOld.letter != letter || pOld.base != base;
}

/// Écran ou liste vide : la borne, puis le texte qui dit quoi faire.
class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.text, this.title});

  final String text;

  /// Titre au-dessus du texte, pour l'accueil vide.
  final String? title;

  @override
  Widget build(BuildContext pContext) {
    final vTheme = Theme.of(pContext);
    final vColors = vTheme.extension<JalonColors>() ?? JalonColors.night;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        children: [
          const BorneMark(size: 72),
          const SizedBox(height: 12),
          if (title != null) ...[
            Text(title!, textAlign: TextAlign.center, style: vTheme.textTheme.headlineSmall),
            const SizedBox(height: 8),
          ],
          Text(
            text,
            textAlign: TextAlign.center,
            style: vTheme.textTheme.bodyMedium?.copyWith(color: vColors.muted),
          ),
        ],
      ),
    );
  }
}
