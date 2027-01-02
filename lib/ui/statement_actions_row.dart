import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/weekly_send.dart';
import 'letters_screen.dart';
import 'statement_action_tile.dart';

/// La rangée d'actions du haut de « Relevés » : ajouter des relevés, la galerie, le PC quand il est
/// réglé, et les courriers types.
class StatementActionsRow extends StatelessWidget {
  const StatementActionsRow({
    super.key,
    required this.onPick,
    required this.onPhotos,
    required this.hasPc,
    required this.pcWaiting,
    required this.lastFetch,
    required this.now,
    required this.onFromPc,
    required this.onCheckPc,
  });

  final VoidCallback onPick;
  final VoidCallback onPhotos;
  final bool hasPc;

  /// Fichiers qui attendent sur le PC, connus après une vérification.
  final int? pcWaiting;
  final DateTime? lastFetch;
  final DateTime now;
  final VoidCallback onFromPc;
  final VoidCallback onCheckPc;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: StatementActionTile(
            tileKey: const Key('statements-pick'),
            icon: Icons.upload_file_outlined,
            label: vTexts.statementsChoose,
            filled: true,
            onTap: onPick,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: StatementActionTile(
            tileKey: const Key('statements-photos'),
            icon: Icons.photo_library_outlined,
            label: vTexts.proofGallery,
            onTap: onPhotos,
          ),
        ),
        if (hasPc) ...[
          const SizedBox(width: 8),
          Expanded(
            child: StatementActionTile(
              tileKey: const Key('statements-from-pc'),
              icon: Icons.computer_outlined,
              label: vTexts.statementsFromPc,
              badge: pcWaiting != null && pcWaiting! > 0 ? '${pcWaiting!}' : null,
              light: fetchLevelOf(lastFetch, now),
              onTap: onFromPc,
              onCheck: onCheckPc,
              checkTooltip: vTexts.pcBoxCheck,
            ),
          ),
        ],
        const SizedBox(width: 8),
        Expanded(
          child: StatementActionTile(
            tileKey: const Key('letters-open'),
            icon: Icons.mail_outline,
            label: vTexts.lettersOpen,
            onTap: () => Navigator.of(pContext).push(
              MaterialPageRoute<void>(builder: (_) => LettersScreen(today: now)),
            ),
          ),
        ),
      ],
    );
  }
}
