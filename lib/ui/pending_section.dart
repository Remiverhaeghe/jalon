import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/pending.dart';
import '../logic/profiles.dart';
import '../state/papers_controller.dart';
import 'folder_screen.dart';
import 'letter_text.dart';
import 'letters_screen.dart';
import 'paper_text.dart';

/// Les démarches parties et sans réponse, sur l'accueil, avec le nombre de jours. Passé
/// [followUpDays] jours, la ligne propose la relance.
class PendingSection extends StatelessWidget {
  const PendingSection({
    super.key,
    required this.papers,
    this.followUpDays = followUpAfterDays,
    this.view = const ProfileView.all(),
  });

  final PapersController papers;

  /// Jours sans réponse avant de proposer la relance.
  final int followUpDays;

  /// Profil montré : seules les démarches de ses dossiers apparaissent.
  final ProfileView view;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return ListenableBuilder(
      listenable: papers,
      builder: (pBuilder, _) {
        final vPending = [
          for (final vOne in pendingTodos(papers.data, papers.now))
            if (view.shows(vOne.folder.ownerId)) vOne,
        ];
        if (vPending.isEmpty) {
          return const SizedBox.shrink();
        }

        return Card(
          key: const Key('pending-section'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: Text(
                    vTexts.pendingTitle(vPending.length),
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                ),
                for (final vOne in vPending)
                  ListTile(
                    key: Key('pending-${vOne.todo.id}'),
                    dense: true,
                    title: Text(vOne.todo.title),
                    subtitle: Text(
                      '${vOne.folder.name} · ${todoStageLabel(vTexts, vOne.todo.stage)}, '
                      '${vTexts.pendingDays(vOne.days)}',
                    ),
                    trailing: vOne.isDue(followUpDays)
                        ? TextButton(
                            key: Key('pending-followup-${vOne.todo.id}'),
                            onPressed: () => Navigator.of(pContext).push(
                              MaterialPageRoute<void>(
                                builder: (_) => LettersScreen(
                                  today: papers.now,
                                  initialKind: LetterKind.followUp,
                                  initialDetail: vOne.todo.title,
                                  initialDate: vOne.todo.sentOn,
                                ),
                              ),
                            ),
                            child: Text(vTexts.pendingFollowUp),
                          )
                        : null,
                    onTap: () => Navigator.of(pContext).push(
                      MaterialPageRoute<void>(
                        builder: (_) => FolderScreen(papers: papers, folderId: vOne.folder.id),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
