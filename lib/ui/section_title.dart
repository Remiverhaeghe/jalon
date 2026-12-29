import 'package:flutter/material.dart';

/// Titre d'une section : une pastille ronde avec son icône, puis le mot. Sert à repérer d'un coup
/// d'œil chaque bloc d'un écran long, sans passer par des flèches.
Widget sectionTitle(BuildContext pContext, IconData pIcon, String pText) {
  final vColor = Theme.of(pContext).colorScheme.primary;

  return Padding(
    padding: const EdgeInsets.only(top: 4, bottom: 4),
    child: Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: vColor.withValues(alpha: 0.16), shape: BoxShape.circle),
          child: Icon(pIcon, size: 18, color: vColor),
        ),
        const SizedBox(width: 10),
        Expanded(child: Text(pText, style: Theme.of(pContext).textTheme.titleMedium)),
      ],
    ),
  );
}
