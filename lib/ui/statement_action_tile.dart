import 'package:flutter/material.dart';

import '../logic/weekly_send.dart';

/// Une des actions du haut de l'écran Relevés : une tuile avec son icône au-dessus du mot, toutes de
/// la même taille. Celle du PC porte en plus la pastille des fichiers en attente, le feu de la
/// dernière récupération et le bouton de vérification.
class StatementActionTile extends StatelessWidget {
  const StatementActionTile({
    super.key,
    required this.tileKey,
    required this.icon,
    required this.label,
    required this.onTap,
    this.filled = false,
    this.badge,
    this.light,
    this.onCheck,
    this.checkTooltip,
  });

  final Key tileKey;
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool filled;
  final String? badge;
  final SendLevel? light;
  final VoidCallback? onCheck;
  final String? checkTooltip;

  @override
  Widget build(BuildContext pContext) {
    final vScheme = Theme.of(pContext).colorScheme;
    final vForeground = filled ? vScheme.onPrimary : vScheme.onSurface;

    return Stack(
      children: [
        Material(
          color: filled ? vScheme.primary : vScheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: tileKey,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 88),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Badge(
                      key: badge == null ? null : const Key('statements-pc-waiting'),
                      isLabelVisible: badge != null,
                      label: Text(badge ?? ''),
                      child: Icon(icon, size: 28, color: vForeground),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      label,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(pContext).textTheme.labelLarge?.copyWith(color: vForeground),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (light case final SendLevel vLevel)
          Positioned(
            left: 8,
            top: 8,
            child: Container(
              key: Key('pc-fetch-light-${vLevel.name}'),
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: switch (vLevel) {
                  SendLevel.fresh => Colors.green,
                  SendLevel.late => Colors.orange,
                  SendLevel.silent => Colors.red,
                },
                shape: BoxShape.circle,
              ),
            ),
          ),
        if (onCheck != null)
          Positioned(
            right: 0,
            top: 0,
            child: IconButton(
              key: const Key('statements-pc-check'),
              tooltip: checkTooltip,
              visualDensity: VisualDensity.compact,
              icon: const Icon(Icons.sync, size: 20),
              onPressed: onCheck,
            ),
          ),
      ],
    );
  }
}
