import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/setup_guide.dart';
import '../state/papers_controller.dart';
import '../state/setup_guide_store.dart';
import '../state/settings_controller.dart';

/// Sur l'accueil : l'avancée du guide de démarrage, tant qu'il reste des étapes à régler. Un geste
/// ouvre le guide ; la carte disparaît toute seule quand tout est réglé.
class GuideHomeCard extends StatelessWidget {
  const GuideHomeCard({
    super.key,
    required this.settings,
    required this.papers,
    required this.now,
    required this.onOpen,
  });

  final SettingsController settings;
  final PapersController papers;
  final DateTime now;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return ListenableBuilder(
      listenable: Listenable.merge([settings, papers]),
      builder: (pBuilder, _) {
        final vState = guideSnapshot(settings, papers, now, null);
        final vProgress = guideProgress(vState.facts, vState.skipped);
        if (vProgress.settled >= vProgress.total) {
          return const SizedBox.shrink();
        }
        final vScheme = Theme.of(pContext).colorScheme;

        return Card(
          key: const Key('guide-home-card'),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onOpen,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  SizedBox(
                    width: 44,
                    height: 44,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CircularProgressIndicator(
                          value: vProgress.settled / vProgress.total,
                          strokeWidth: 5,
                          strokeCap: StrokeCap.round,
                          backgroundColor: vScheme.surfaceContainerHighest,
                        ),
                        Icon(Icons.checklist, size: 20, color: vScheme.primary),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      vTexts.guideTitle,
                      style: Theme.of(pContext).textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    '${vProgress.settled}/${vProgress.total}',
                    key: const Key('guide-home-count'),
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
