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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [for (final vFigure in figures) Expanded(child: vFigure)],
          ),
        ],
      ),
    ),
  );
}

/// Une ligne de tableau : le libellé à gauche, le montant à droite, un repère facultatif dessous.
class LineRow extends StatelessWidget {
  const LineRow({super.key, required this.label, required this.value, this.hint});

  final String label;
  final String value;
  final String? hint;

  @override
  Widget build(BuildContext pContext) {
    final vStyles = Theme.of(pContext).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, maxLines: 2, overflow: TextOverflow.ellipsis)),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(value, style: vStyles.titleSmall),
              if (hint != null)
                Text(
                  hint!,
                  style: vStyles.bodySmall?.copyWith(color: Theme.of(pContext).colorScheme.outline),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Une ligne de tableau : un libellé et des cellules chiffrées de même largeur.
typedef TableEntry = ({Key key, String label, List<String> cells});

/// Un petit tableau : titres de colonnes courts, puis une ligne par entrée.
class FigureTable extends StatelessWidget {
  const FigureTable({super.key, required this.headers, required this.entries});

  final List<String> headers;
  final List<TableEntry> entries;

  @override
  Widget build(BuildContext pContext) {
    final vStyles = Theme.of(pContext).textTheme;
    final vMuted = vStyles.bodySmall?.copyWith(color: Theme.of(pContext).colorScheme.outline);

    Widget cells(List<String> pCells, TextStyle? pStyle) => Expanded(
      flex: 2 * pCells.length,
      child: Row(
        children: [
          for (final vCell in pCells)
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(vCell, style: pStyle),
              ),
            ),
        ],
      ),
    );

    return Column(
      children: [
        Row(
          children: [
            const Expanded(flex: 3, child: SizedBox.shrink()),
            cells(headers, vMuted),
          ],
        ),
        for (final vEntry in entries)
          Padding(
            key: vEntry.key,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(vEntry.label, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
                cells(vEntry.cells, vStyles.bodyMedium),
              ],
            ),
          ),
      ],
    );
  }
}

/// Une pastille ronde chiffrée : grise à zéro, colorée dès qu'il y a quelque chose à voir.
class CountDot extends StatelessWidget {
  const CountDot({super.key, required this.count, required this.color});

  final int count;
  final Color color;

  @override
  Widget build(BuildContext pContext) {
    final vActive = count > 0;
    final vTone = vActive ? color : Theme.of(pContext).colorScheme.outline;

    return Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: vTone.withValues(alpha: vActive ? 0.2 : 0.08),
        border: Border.all(color: vTone, width: 1.5),
      ),
      child: Text('$count', style: Theme.of(pContext).textTheme.labelMedium),
    );
  }
}
