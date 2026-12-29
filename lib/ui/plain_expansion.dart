import 'package:flutter/material.dart';

/// Un bloc qui se déplie sans chevron : une icône à gauche et un « + » qui devient « − » à droite.
class PlainExpansion extends StatefulWidget {
  const PlainExpansion({
    super.key,
    this.tileKey,
    required this.icon,
    required this.title,
    required this.children,
  });

  /// Clé de la ligne qui se déplie, celle sur laquelle on touche.
  final Key? tileKey;
  final IconData icon;
  final String title;
  final List<Widget> children;

  @override
  State<PlainExpansion> createState() => _PlainExpansionState();
}

class _PlainExpansionState extends State<PlainExpansion> {
  var _open = false;

  @override
  Widget build(BuildContext pContext) {
    final vColor = Theme.of(pContext).colorScheme.primary;

    return ExpansionTile(
      key: widget.tileKey,
      leading: Icon(widget.icon, color: vColor),
      title: Text(widget.title),
      trailing: Icon(_open ? Icons.remove_circle_outline : Icons.add_circle_outline),
      tilePadding: EdgeInsets.zero,
      onExpansionChanged: (pOpen) => setState(() => _open = pOpen),
      children: widget.children,
    );
  }
}
