import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/identity_documents.dart';
import '../logic/identity_timeline.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import 'folder_card.dart';
import 'folder_screen.dart';
import 'paper_text.dart' show identityKindText;

/// Ce qui expire dans l'année pour tout le foyer : une carte par pièce, du plus pressé au moins
/// pressé, avec un feu (expirée, à renouveler, valable) et le nombre de jours.
class IdentityTimelineScreen extends StatelessWidget {
  const IdentityTimelineScreen({
    super.key,
    required this.papers,
    this.settings,
    this.folderIds,
  });

  final PapersController papers;
  final SettingsController? settings;

  /// Les dossiers montrés ; tous quand il est nul.
  final Set<String>? folderIds;

  static Color _lightOf(IdentityState pState, ColorScheme pScheme) => switch (pState) {
    IdentityState.expired => pScheme.error,
    IdentityState.renewSoon => Colors.amber.shade600,
    _ => Colors.green.shade400,
  };

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vScheme = Theme.of(pContext).colorScheme;
    final vDate = DateFormat.yMMMd(Localizations.localeOf(pContext).toString());

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.identityTimelineTitle)),
      body: ListenableBuilder(
        listenable: papers,
        builder: (pBuilder, _) {
          final vEntries = identityTimeline(
            papers.data.identities,
            papers.folders,
            papers.now,
            pFolderIds: folderIds,
          );
          if (vEntries.isEmpty) {
            return Center(
              key: const Key('identity-timeline-empty'),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified_outlined, size: 48, color: Colors.green.shade400),
                  const SizedBox(height: 8),
                  Text(vTexts.identityTimelineEmpty),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(top: 8, bottom: 32),
            children: [
              for (final vEntry in vEntries)
                FolderCard(
                  key: Key('identity-timeline-${vEntry.document.id}'),
                  name: vEntry.folder.name,
                  subtitle: Text(
                    '${identityKindText(vTexts, vEntry.document.kind)} · '
                    '${vDate.format(vEntry.document.expires!)}',
                  ),
                  trailing: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.circle,
                        key: Key('identity-light-${vEntry.document.id}-${vEntry.state.name}'),
                        color: _lightOf(vEntry.state, vScheme),
                        size: 16,
                      ),
                      Text(
                        vEntry.days < 0
                            ? vTexts.identityTimelineLate(-vEntry.days)
                            : vTexts.identityTimelineDays(vEntry.days),
                        style: Theme.of(pContext).textTheme.labelSmall,
                      ),
                    ],
                  ),
                  onTap: () => Navigator.of(pContext).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FolderScreen(
                        papers: papers,
                        folderId: vEntry.folder.id,
                        settings: settings,
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
