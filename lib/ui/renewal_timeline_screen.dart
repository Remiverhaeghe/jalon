import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/renewal_timeline.dart';
import '../state/items_controller.dart';

/// Ce qui se termine ou se renouvelle dans l'année, par urgence : un feu, la date, le nombre de
/// jours et la démarche à faire pour chaque ligne.
class RenewalTimelineScreen extends StatelessWidget {
  const RenewalTimelineScreen({super.key, required this.items});

  final ItemsController items;

  static IconData _iconOf(DueKind pKind) => switch (pKind) {
    DueKind.renewal => Icons.autorenew,
    DueKind.notice => Icons.event_busy_outlined,
    DueKind.expiry => Icons.verified_outlined,
    DueKind.endOfLife => Icons.build_circle_outlined,
    DueKind.promoEnd => Icons.price_change_outlined,
    DueKind.maintenance => Icons.build_outlined,
    DueKind.mileage => Icons.speed,
  };

  static String _stepOf(AppLocalizations pTexts, DueKind pKind) => switch (pKind) {
    DueKind.renewal => pTexts.renewalStepRenewal,
    DueKind.notice => pTexts.renewalStepNotice,
    DueKind.expiry => pTexts.renewalStepExpiry,
    DueKind.endOfLife => pTexts.renewalStepEndOfLife,
    DueKind.promoEnd => pTexts.renewalStepPromoEnd,
    DueKind.maintenance || DueKind.mileage => '',
  };

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vScheme = Theme.of(pContext).colorScheme;
    final vDate = DateFormat.yMMMd(Localizations.localeOf(pContext).toString());

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.renewalTitle)),
      body: ListenableBuilder(
        listenable: items,
        builder: (pBuilder, _) {
          final vEntries = renewalTimeline(items.items, items.now);
          if (vEntries.isEmpty) {
            return Center(
              key: const Key('renewal-empty'),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.verified_outlined, size: 48, color: Colors.green.shade400),
                  const SizedBox(height: 8),
                  Text(vTexts.renewalEmpty),
                ],
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              for (final vEntry in vEntries)
                ListTile(
                  key: Key('renewal-${vEntry.event.item.id}-${vEntry.event.kind.name}'),
                  leading: Icon(
                    Icons.circle,
                    key: Key('renewal-tier-${vEntry.event.item.id}-${vEntry.tier.name}'),
                    color: switch (vEntry.tier) {
                      RenewalTier.urgent => vScheme.error,
                      RenewalTier.soon => Colors.amber.shade600,
                      RenewalTier.later => Colors.green.shade400,
                    },
                    size: 16,
                  ),
                  title: Text(vEntry.event.item.name),
                  subtitle: Row(
                    children: [
                      Icon(_iconOf(vEntry.event.kind), size: 16),
                      const SizedBox(width: 6),
                      Expanded(child: Text(_stepOf(vTexts, vEntry.event.kind))),
                    ],
                  ),
                  trailing: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(vDate.format(vEntry.event.date)),
                      Text(
                        vEntry.days < 0
                            ? vTexts.renewalLate(-vEntry.days)
                            : vTexts.renewalDays(vEntry.days),
                        style: Theme.of(pContext).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
