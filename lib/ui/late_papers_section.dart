import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/late_papers.dart';
import '../logic/profiles.dart';
import '../state/papers_controller.dart';
import 'folder_screen.dart';
import 'paper_text.dart';

/// Papiers attendus depuis au moins deux mois, sur l'accueil : une ligne par papier, qui ouvre le
/// dossier. Rien ne s'affiche quand rien n'est en retard.
class LatePapersSection extends StatelessWidget {
  const LatePapersSection({super.key, required this.papers, this.view = const ProfileView.all()});

  final PapersController papers;

  /// Profil montré : seuls ses dossiers comptent.
  final ProfileView view;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return ListenableBuilder(
      listenable: papers,
      builder: (pBuilder, _) {
        final vLate = [
          for (final vPaper in latePapers(papers.data, papers.now))
            if (view.shows(vPaper.folder.ownerId)) vPaper,
        ];
        final vStale = [
          for (final vPaper in stalePapers(papers.data, papers.now))
            if (view.shows(vPaper.folder.ownerId)) vPaper,
        ];
        if (vLate.isEmpty && vStale.isEmpty) {
          return const SizedBox.shrink();
        }

        return Card(
          key: const Key('late-papers'),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (vLate.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                    child: Text(
                      vTexts.latePapersTitle,
                      style: Theme.of(pContext).textTheme.titleMedium,
                    ),
                  ),
                for (final vOne in vLate.take(5))
                  ListTile(
                    key: Key(
                      'late-${vOne.missing.rule.id}-${vOne.missing.period.toIso8601String()}',
                    ),
                    title: Text(
                      vTexts.latePapersRow(
                        paperKindLabel(vTexts, vOne.missing.rule.kind),
                        periodText(
                          vLanguage,
                          vOne.missing.period,
                          vOne.missing.rule.effectiveCadence,
                        ),
                      ),
                    ),
                    subtitle: Text(vTexts.latePapersMonths(vOne.folder.name, vOne.months)),
                    onTap: () => Navigator.of(pContext).push(
                      MaterialPageRoute<void>(
                        builder: (_) => FolderScreen(papers: papers, folderId: vOne.folder.id),
                      ),
                    ),
                  ),
                for (final vOne in vStale.take(3))
                  ListTile(
                    key: Key('stale-${vOne.folder.id}-${vOne.kind.name}'),
                    leading: const Icon(Icons.update),
                    title: Text(vTexts.stalePaperRow(paperKindLabel(vTexts, vOne.kind), vOne.year)),
                    subtitle: Text(vOne.folder.name),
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
