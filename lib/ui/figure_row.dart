import 'package:flutter/material.dart';

/// Un chiffre et son mot, au lieu d'une phrase : le montant en gros, le libellé en petit dessous.
class Figure extends StatelessWidget {
  const Figure({super.key, required this.label, required this.value, this.color});

  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext pContext) {
    final vStyles = Theme.of(pContext).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, style: vStyles.titleMedium?.copyWith(color: color)),
        ),
        Text(
          label,
          style: vStyles.bodySmall?.copyWith(color: Theme.of(pContext).colorScheme.outline),
        ),
      ],
    );
  }
}

/// Une rangée de chiffres de même largeur, sous un titre court facultatif.
class FigureRow extends StatelessWidget {
  const FigureRow({super.key, required this.figures, this.title});

  final List<Figure> figures;
  final String? title;

  @override
  Widget build(BuildContext pContext) => Card(
    margin: const EdgeInsets.only(bottom: 8),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null) ...[
            Text(title!, style: Theme.of(pContext).textTheme.labelLarge),
            const SizedBox(height: 8),
          ],
          Row(
            children: [
              for (final vFigure in figures) Expanded(child: vFigure),
            ],
          ),
        ],
      ),
    ),
  );
}
