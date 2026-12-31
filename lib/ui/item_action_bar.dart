import 'package:flutter/material.dart';

/// Une action de la fiche : son icône, son nom (infobulle) et ce qu'elle fait.
class ItemAction {
  const ItemAction({
    required this.key,
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.danger = false,
  });

  final Key key;
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool danger;
}

/// Les actions voisines d'une fiche, en une rangée d'icônes au lieu d'une pile de boutons.
class ItemActionBar extends StatelessWidget {
  const ItemActionBar({super.key, required this.actions});

  final List<ItemAction> actions;

  @override
  Widget build(BuildContext pContext) {
    final vError = Theme.of(pContext).colorScheme.error;

    return Wrap(
      alignment: WrapAlignment.center,
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final vAction in actions)
          IconButton.filledTonal(
            key: vAction.key,
            icon: Icon(vAction.icon, color: vAction.danger ? vError : null),
            tooltip: vAction.tooltip,
            onPressed: vAction.onTap,
          ),
      ],
    );
  }
}
