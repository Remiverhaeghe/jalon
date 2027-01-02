import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';
import '../state/papers_controller.dart';
import 'paper_shelf.dart';

/// En tête de « Relevés » : combien de relevés gardés ont été relus, puis les relevés eux-mêmes en
/// pastilles à ouvrir.
class StatementsStoredNote extends StatelessWidget {
  const StatementsStoredNote({
    super.key,
    required this.papers,
    required this.loading,
    required this.count,
    this.done = 0,
    this.total = 0,
  });

  final PapersController papers;
  final bool loading;
  final int count;

  /// Relevés relus sur le total, pour la barre qui avance pendant la lecture.
  final int done;
  final int total;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Padding(
      key: const Key('statements-stored'),
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (loading) ...[
            LinearProgressIndicator(
              key: const Key('statements-stored-bar'),
              value: total > 0 ? done / total : null,
            ),
            if (total > 0) ...[
              const SizedBox(height: 6),
              Text(vTexts.importProgressStep(done, total)),
            ],
          ] else
            Text(count == 0 ? vTexts.statementsStoredNone : vTexts.statementsStoredCount(count)),
          const SizedBox(height: 8),
          PaperShelf(papers: papers, kinds: const {PaperKind.bankStatement}, max: 24),
        ],
      ),
    );
  }
}
