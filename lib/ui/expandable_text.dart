import 'package:flutter/material.dart';

/// Texte explicatif : affiché en entier, sans « + » à toucher. Les explications sont écrites
/// courtes, une ou deux phrases.
class ExpandableText extends StatelessWidget {
  const ExpandableText(this.text, {super.key, this.style, this.textAlign, this.collapsedLines = 2});

  final String text;
  final TextStyle? style;
  final TextAlign? textAlign;

  /// Gardé pour les appels existants : le texte n'est plus replié.
  final int collapsedLines;

  @override
  Widget build(BuildContext pContext) => Text(text, style: style, textAlign: textAlign);
}
