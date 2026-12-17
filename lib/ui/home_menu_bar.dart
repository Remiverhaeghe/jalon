import 'package:flutter/material.dart';

import 'theme.dart';

/// Une entrée du menu de l'accueil : une icône, un mot et ce qu'elle ouvre.
class HomeMenuEntry {
  const HomeMenuEntry({required this.icon, required this.label, required this.onTap, this.key});

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Key? key;
}

/// Menu de l'accueil sous la barre de titre : des pastilles avec icône et mot, qui défilent au doigt
/// quand elles ne tiennent pas en largeur. Un fondu à droite montre qu'il y en a d'autres.
class HomeMenuBar extends StatelessWidget implements PreferredSizeWidget {
  const HomeMenuBar({super.key, required this.entries});

  final List<HomeMenuEntry> entries;

  static const _height = 52.0;

  @override
  Size get preferredSize => const Size.fromHeight(_height);

  @override
  Widget build(BuildContext pContext) {
    final vColors = JalonColors.of(pContext);

    return SizedBox(
      height: _height,
      child: ShaderMask(
        shaderCallback: (pBounds) => const LinearGradient(
          colors: [Colors.white, Colors.white, Colors.transparent],
          stops: [0, 0.9, 1],
        ).createShader(pBounds),
        blendMode: BlendMode.dstIn,
        child: ListView.separated(
          key: const Key('home-menu'),
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(12, 4, 24, 8),
          itemCount: entries.length,
          separatorBuilder: (_, _) => const SizedBox(width: 8),
          itemBuilder: (pItem, pIndex) {
            final vEntry = entries[pIndex];

            return Tooltip(
              message: vEntry.label,
              child: ActionChip(
                key: vEntry.key,
                avatar: Icon(vEntry.icon, size: 18, color: vColors.subscription),
                label: Text(vEntry.label),
                backgroundColor: vColors.surface,
                side: BorderSide(color: vColors.track),
                onPressed: vEntry.onTap,
              ),
            );
          },
        ),
      ),
    );
  }
}
