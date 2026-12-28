import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/renegotiate.dart';
import '../logic/subscription_overlap.dart';
import '../state/items_controller.dart';
import 'item_detail_screen.dart';
import 'expandable_text.dart';

String _reasonText(
  AppLocalizations pTexts,
  String pLanguage,
  RenegotiateCandidate pCandidate,
  RenegotiateReason pReason,
) => switch (pReason) {
  RenegotiateReason.recentRise => pTexts.renegotiateReasonRise(
    formatMoney(pCandidate.riseYearlyCents, pLanguage: pLanguage),
  ),
  RenegotiateReason.renewalSoon => pTexts.renegotiateReasonRenewal,
  RenegotiateReason.costly => pTexts.renegotiateReasonCostly,
};

/// Les abonnements à regarder avant qu'ils ne se renouvellent : hausse récente, renouvellement
/// proche, coût élevé. Aucune économie n'est devinée.
class RenegotiateScreen extends StatelessWidget {
  const RenegotiateScreen({super.key, required this.items});

  final ItemsController items;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.renegotiateTitle)),
      body: ListenableBuilder(
        listenable: items,
        builder: (pBuilder, _) {
          final vFound = renegotiationCandidates(items.items, items.now);
          final vOverlaps = overlappingSubscriptions(items.items, items.now);
          final vReserve = annualReserveMonthlyCents(items.items, items.now);

          return ListView(
            padding: const EdgeInsets.all(8),
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: ExpandableText(vTexts.renegotiateHint),
              ),
              if (vFound.isEmpty)
                Padding(padding: const EdgeInsets.all(8), child: Text(vTexts.renegotiateNone)),
              for (final vGroup in vOverlaps)
                ListTile(
                  key: Key('overlap-${vGroup.kind.name}'),
                  leading: Icon(Icons.layers_outlined, color: Colors.amber.shade600),
                  title: Text(
                    vTexts.overlapTitle(
                      switch (vGroup.kind) {
                        OverlapKind.streaming => vTexts.overlapStreaming,
                        OverlapKind.music => vTexts.overlapMusic,
                        OverlapKind.storage => vTexts.overlapStorage,
                      },
                      vGroup.items.map((pOne) => pOne.name).join(', '),
                    ),
                  ),
                  subtitle: Text(
                    vTexts.overlapSaving(
                      formatMoney(vGroup.savingYearlyCents, pLanguage: vLanguage),
                    ),
                  ),
                ),
              if (vReserve > 0)
                ListTile(
                  key: const Key('annual-reserve'),
                  leading: const Icon(Icons.savings_outlined),
                  title: Text(
                    vTexts.annualReserve(formatMoney(vReserve, pLanguage: vLanguage)),
                  ),
                ),
              for (final vCandidate in vFound)
                ListTile(
                  key: Key('renegotiate-${vCandidate.item.id}'),
                  title: Text(
                    vTexts.renegotiateRow(
                      vCandidate.item.name,
                      formatMoney(vCandidate.yearlyCents, pLanguage: vLanguage),
                    ),
                  ),
                  subtitle: Text(
                    [
                      for (final vReason in vCandidate.reasons)
                        _reasonText(vTexts, vLanguage, vCandidate, vReason),
                    ].join('\n'),
                  ),
                  isThreeLine: vCandidate.reasons.length > 1,
                  onTap: () => Navigator.of(pContext).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ItemDetailScreen(items: items, id: vCandidate.item.id),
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
