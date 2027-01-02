import 'package:flutter/material.dart';

/// Une carte de dossier : une pastille d'initiale à la couleur du dossier, le nom, les types de
/// papiers dessous et les compteurs à droite. La couleur vient du nom, toujours la même.
class FolderCard extends StatelessWidget {
  const FolderCard({
    super.key,
    required this.name,
    required this.onTap,
    this.onLongPress,
    this.subtitle,
    this.trailing,
  });

  final String name;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Widget? subtitle;
  final Widget? trailing;

  /// Une teinte de 0 à 359, fixe pour un nom.
  static double hueOf(String pName) {
    var vHash = 0;
    for (final vUnit in pName.codeUnits) {
      vHash = (vHash * 31 + vUnit) % 360;
    }

    return vHash.toDouble();
  }

  @override
  Widget build(BuildContext pContext) {
    final vDark = Theme.of(pContext).brightness == Brightness.dark;
    final vHue = hueOf(name);
    final vBack = HSLColor.fromAHSL(1, vHue, 0.45, vDark ? 0.28 : 0.86).toColor();
    final vFront = HSLColor.fromAHSL(1, vHue, 0.55, vDark ? 0.85 : 0.28).toColor();
    final vInitial = name.trim().isEmpty ? '?' : name.trim().characters.first.toUpperCase();

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        onTap: onTap,
        onLongPress: onLongPress,
        contentPadding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
        leading: CircleAvatar(
          radius: 24,
          backgroundColor: vBack,
          child: Text(
            vInitial,
            style: TextStyle(color: vFront, fontSize: 20, fontWeight: FontWeight.w600),
          ),
        ),
        title: Text(name, style: Theme.of(pContext).textTheme.titleMedium),
        subtitle: subtitle,
        trailing: trailing,
      ),
    );
  }
}
