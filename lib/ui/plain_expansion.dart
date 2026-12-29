import 'package:flutter/material.dart';

/// Un bloc qui se déplie sans chevron : une icône à gauche et un « + » qui devient « − » à droite.
class PlainExpansion extends StatefulWidget {
  const PlainExpansion({
    super.key,
    this.tileKey,
    required this.icon,
    required this.title,
    required this.children,
    this.subtitle,
    this.iconColor,
    this.initiallyExpanded = false,
    this.tilePadding = EdgeInsets.zero,
    this.childrenPadding,
    this.expandedCrossAxisAlignment,
  });

  /// Clé de la ligne qui se déplie, celle sur laquelle on touche.
  final Key? tileKey;
  final IconData icon;
  final String title;
  final List<Widget> children;
  final Widget? subtitle;
  final Color? iconColor;
  final bool initiallyExpanded;
  final EdgeInsetsGeometry? tilePadding;
  final EdgeInsetsGeometry? childrenPadding;
  final CrossAxisAlignment? expandedCrossAxisAlignment;

  @override
  State<PlainExpansion> createState() => _PlainExpansionState();
}

class _PlainExpansionState extends State<PlainExpansion> {
  late var _open = widget.initiallyExpanded;

  @override
  Widget build(BuildContext pContext) {
    final vColor = widget.iconColor ?? Theme.of(pContext).colorScheme.primary;

    return ExpansionTile(
      key: widget.tileKey,
      leading: Icon(widget.icon, color: vColor),
      title: Text(widget.title),
      subtitle: widget.subtitle,
      initiallyExpanded: widget.initiallyExpanded,
      childrenPadding: widget.childrenPadding,
      expandedCrossAxisAlignment: widget.expandedCrossAxisAlignment,
      trailing: Icon(_open ? Icons.remove_circle_outline : Icons.add_circle_outline),
      tilePadding: widget.tilePadding,
      onExpansionChanged: (pOpen) => setState(() => _open = pOpen),
      children: widget.children,
    );
  }
}
