import 'package:flutter/material.dart';

/// Une icône et une fraction « 10/12 » : [value] sur [total]. Pleine couleur quand tout y est (ou
/// quand il n'y a rien à compter), teinte [color] tant qu'il en reste.
class RatioChip extends StatelessWidget {
  const RatioChip({
    super.key,
    required this.icon,
    required this.value,
    required this.total,
    required this.color,
  });

  final IconData icon;
  final int value;
  final int total;
  final Color color;

  @override
  Widget build(BuildContext pContext) {
    final vComplete = value >= total;
    final vTone = vComplete ? Theme.of(pContext).colorScheme.outline : color;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(14),
        color: vTone.withValues(alpha: vComplete ? 0.08 : 0.2),
        border: Border.all(color: vTone, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: vTone),
          const SizedBox(width: 4),
          Text('$value/$total', style: Theme.of(pContext).textTheme.labelMedium),
        ],
      ),
    );
  }
}
