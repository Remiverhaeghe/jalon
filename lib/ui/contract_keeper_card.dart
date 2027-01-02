import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/contract_links.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import 'theme.dart';

/// Sous le filtre « Abonnements » : combien d'abonnements ont leur contrat rangé (pastille verte si
/// tous, orange sinon) et les noms de ceux qui n'en ont pas. Absente sans abonnement en cours.
class ContractKeeperCard extends StatelessWidget {
  const ContractKeeperCard({
    super.key,
    required this.items,
    required this.papers,
    required this.settings,
  });

  final ItemsController items;
  final PapersController papers;
  final SettingsController settings;

  @override
  Widget build(BuildContext pContext) => ListenableBuilder(
    listenable: Listenable.merge([items, papers, settings]),
    builder: (pBuilder, _) {
      final vStates = contractStates(
        items.items,
        contractLinksFromJson(settings.rawSetting(contractLinksKey)),
        {for (final vPaper in papers.data.papers) vPaper.id},
      );
      if (vStates.isEmpty) {
        return const SizedBox.shrink();
      }
      final vKept = vStates.where((pOne) => pOne.kept).length;
      final vMissing = vStates.where((pOne) => !pOne.kept).toList();
      final vColors = Theme.of(pContext).extension<JalonColors>() ?? JalonColors.night;
      final vLight = vMissing.isEmpty ? Colors.green.shade400 : Colors.amber.shade600;

      return Card(
        key: const Key('contract-keeper'),
        margin: const EdgeInsets.only(bottom: 8),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.description_outlined),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      AppLocalizations.of(pContext).contractKeeperTitle,
                      style: Theme.of(pContext).textTheme.titleSmall,
                    ),
                  ),
                  Icon(
                    Icons.circle,
                    size: 14,
                    key: Key('contract-keeper-${vMissing.isEmpty ? 'good' : 'watch'}'),
                    color: vLight,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$vKept / ${vStates.length}',
                    key: const Key('contract-keeper-count'),
                    style: Theme.of(pContext).textTheme.titleMedium,
                  ),
                ],
              ),
              if (vMissing.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (final vOne in vMissing.take(6))
                      Row(
                        key: Key('contract-missing-${vOne.item.id}'),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.circle, size: 8, color: Colors.amber.shade600),
                          const SizedBox(width: 4),
                          Text(
                            vOne.item.name,
                            style: Theme.of(
                              pContext,
                            ).textTheme.bodySmall?.copyWith(color: vColors.muted),
                          ),
                        ],
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
