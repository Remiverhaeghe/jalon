import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/renewal_timeline.dart';
import '../state/items_controller.dart';
import 'renewal_timeline_screen.dart';

/// Carte de l'accueil : ce qui se termine ou se renouvelle dans les trois mois, en deux pastilles
/// chiffrées (ce mois-ci en rouge, dans les trois mois en orange). Un toucher ouvre la frise de
/// l'année. Absente quand rien ne presse.
class RenewalHomeCard extends StatelessWidget {
  const RenewalHomeCard({super.key, required this.items});

  final ItemsController items;

  Widget _pill(IconData pIcon, Color pColor, Key pKey, int pCount) => Row(
    key: pKey,
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(pIcon, color: pColor, size: 20),
      const SizedBox(width: 4),
      Text(
        '$pCount',
        style: TextStyle(color: pColor, fontWeight: FontWeight.w700, fontSize: 18),
      ),
    ],
  );

  @override
  Widget build(BuildContext pContext) => ListenableBuilder(
    listenable: items,
    builder: (pBuilder, _) {
      final vEntries = renewalTimeline(items.items, items.now);
      final vUrgent = vEntries.where((pOne) => pOne.tier == RenewalTier.urgent).length;
      final vSoon = vEntries.where((pOne) => pOne.tier == RenewalTier.soon).length;
      if (vUrgent + vSoon == 0) {
        return const SizedBox.shrink();
      }

      return Card(
        key: const Key('home-renewals'),
        margin: const EdgeInsets.only(top: 8),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.of(
            pContext,
          ).push(MaterialPageRoute<void>(builder: (_) => RenewalTimelineScreen(items: items))),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const Icon(Icons.autorenew),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    AppLocalizations.of(pContext).renewalTitle,
                    style: Theme.of(pContext).textTheme.titleSmall,
                  ),
                ),
                if (vUrgent > 0)
                  _pill(
                    Icons.circle,
                    Theme.of(pContext).colorScheme.error,
                    const Key('home-renewals-urgent'),
                    vUrgent,
                  ),
                if (vUrgent > 0 && vSoon > 0) const SizedBox(width: 16),
                if (vSoon > 0)
                  _pill(
                    Icons.circle,
                    Colors.amber.shade600,
                    const Key('home-renewals-soon'),
                    vSoon,
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
