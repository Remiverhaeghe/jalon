import 'package:flutter/material.dart';

import 'theme.dart';

/// Un chiffre clé en tuile : une icône et un mot, la valeur en gros, un détail court.
class KeyTile {
  const KeyTile({
    required this.icon,
    required this.label,
    required this.value,
    this.detail,
    this.color,
    this.valueKey,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? detail;

  /// Couleur de l'icône et de la valeur ; le laiton des abonnements par défaut.
  final Color? color;

  /// Clé de la valeur, pour les tests qui la lisent.
  final Key? valueKey;
}

/// Tuiles sur deux colonnes, trois sur un écran large, de même largeur.
class KeyTileGrid extends StatelessWidget {
  const KeyTileGrid({super.key, required this.tiles});

  final List<KeyTile> tiles;

  @override
  Widget build(BuildContext pContext) => LayoutBuilder(
    builder: (pLayout, pConstraints) {
      final vColumns = pConstraints.maxWidth >= 600 ? 3 : 2;
      const vGap = 8.0;
      final vWidth = (pConstraints.maxWidth - vGap * (vColumns - 1)) / vColumns;

      return Wrap(
        spacing: vGap,
        runSpacing: vGap,
        children: [
          for (final vTile in tiles)
            SizedBox(
              width: vWidth,
              child: _TileView(tile: vTile),
            ),
        ],
      );
    },
  );
}

class _TileView extends StatelessWidget {
  const _TileView({required this.tile});

  final KeyTile tile;

  @override
  Widget build(BuildContext pContext) {
    final vColors = JalonColors.of(pContext);
    final vText = Theme.of(pContext).textTheme;
    final vColor = tile.color ?? vColors.subscription;

    return Semantics(
      container: true,
      label: [tile.label, tile.value, ?tile.detail].join(', '),
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: vColors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: vColors.track),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(tile.icon, size: 16, color: vColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    tile.label,
                    style: vText.labelMedium?.copyWith(color: vColors.muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                tile.value,
                key: tile.valueKey,
                style: vText.titleLarge?.copyWith(color: vColor, fontWeight: FontWeight.w600),
              ),
            ),
            if (tile.detail case final String vDetail)
              Text(vDetail, style: vText.bodySmall?.copyWith(color: vColors.muted)),
          ],
        ),
      ),
    );
  }
}
