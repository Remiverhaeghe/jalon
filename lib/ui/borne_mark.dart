import 'package:flutter/material.dart';

import '../logic/due.dart';
import 'family_shape.dart';
import 'theme.dart';

/// Marque de Jalon : la roue en trois arcs (or pour les abonnements, turquoise pour l'entretien,
/// bleu pour les garanties) et son repère blanc. Même dessin que l'icône (`tool/dessiner_icone.py`)
/// et que l'en-tête des PDF, dans un carré de 100 sur 100.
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
          marker: JalonColors.night.text,
          track: vColors.track,
          subscription: vColors.subscription,
          upkeep: vColors.upkeep,
          warranty: vColors.warranty,
        ),
      ),
    );
  }
}

/// Arcs de la roue, en degrés depuis le haut, dans le sens des aiguilles d'une montre : début et fin
/// de l'or, du turquoise puis du bleu. Partagés avec l'icône et le PDF.
const wheelArcs = [(0.0, 137.5), (145.0, 237.0), (244.5, 301.8)];

/// Peint la roue : piste, trois arcs et repère, aux mesures du carré de 100.
class BornePainter extends CustomPainter {
  const BornePainter({
    required this.marker,
    required this.track,
    required this.subscription,
    required this.upkeep,
    required this.warranty,
  });

  final Color marker;
  final Color track;
  final Color subscription;
  final Color upkeep;
  final Color warranty;

  @override
  void paint(Canvas pCanvas, Size pSize) {
    final vScale = pSize.shortestSide / 100;
    pCanvas.save();
    pCanvas.scale(vScale);
    final vRing = Rect.fromCircle(center: const Offset(50, 54), radius: 32);
    Paint stroke(Color pColor) => Paint()
      ..color = pColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 11;
    pCanvas.drawCircle(const Offset(50, 54), 32, stroke(track));
    final vColors = [subscription, upkeep, warranty];
    for (var vIndex = 0; vIndex < wheelArcs.length; vIndex++) {
      final (vFrom, vTo) = wheelArcs[vIndex];
      const vRad = 3.14159265 / 180;
      pCanvas.drawArc(
        vRing,
        (vFrom - 90) * vRad,
        (vTo - vFrom) * vRad,
        false,
        stroke(vColors[vIndex]),
      );
    }
    pCanvas.drawPath(
      Path()
        ..moveTo(50, 10)
        ..lineTo(56, 21)
        ..lineTo(44, 21)
        ..close(),
      Paint()..color = marker,
    );
    pCanvas.restore();
  }

  @override
  bool shouldRepaint(BornePainter pOld) =>
      pOld.marker != marker ||
      pOld.track != track ||
      pOld.subscription != subscription ||
      pOld.upkeep != upkeep ||
      pOld.warranty != warranty;
}

/// Écran ou liste vide : la borne, puis le texte qui dit quoi faire.
class EmptyNote extends StatelessWidget {
  const EmptyNote({super.key, required this.text, this.title, this.icon, this.family});

  final String text;

  /// Dessin propre à l'écran, dans un disque aux couleurs de sa [family] ; sans lui, la roue.
  final IconData? icon;

  /// Famille dont le disque prend la couleur ; l'abonnement (or) par défaut.
  final DueFamily? family;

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
          if (icon case final IconData vIcon)
            _EmptyIllustration(icon: vIcon, family: family ?? DueFamily.subscription)
          else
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

/// Illustration d'un écran vide : un disque sombre cerclé de la couleur de la famille, l'icône du
/// sujet au centre et la petite forme de la famille en pastille. Cachée aux lecteurs d'écran.
class _EmptyIllustration extends StatelessWidget {
  const _EmptyIllustration({required this.icon, required this.family});

  final IconData icon;
  final DueFamily family;

  @override
  Widget build(BuildContext pContext) {
    final vColors = JalonColors.of(pContext);
    final vColor = familyColor(vColors, family);

    return ExcludeSemantics(
      child: SizedBox(
        key: const Key('empty-illustration'),
        width: 88,
        height: 88,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: vColors.surface,
                border: Border.all(color: vColor, width: 3),
              ),
              child: Icon(icon, size: 38, color: vColor),
            ),
            Positioned(right: 0, top: 0, child: FamilyMark(family: family, size: 26)),
          ],
        ),
      ),
    );
  }
}
