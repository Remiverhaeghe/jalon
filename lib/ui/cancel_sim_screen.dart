import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/cancel_simulation.dart';
import '../logic/money.dart';
import '../state/items_controller.dart';
import 'expandable_text.dart';

/// « Et si je résilie ? » : on coche des abonnements, l'écran additionne l'économie et donne la
/// date où l'arrêt prend vraiment effet. Rien n'est modifié.
class CancelSimScreen extends StatefulWidget {
  const CancelSimScreen({super.key, required this.items});

  final ItemsController items;

  @override
  State<CancelSimScreen> createState() => _CancelSimScreenState();
}

class _CancelSimScreenState extends State<CancelSimScreen> {
  final _picked = <String>{};

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vDate = DateFormat.yMd(vLanguage);
    final vList = cancellable(widget.items.items);
    final vSim = simulateCancel(widget.items.items, _picked, widget.items.now);

    String rowText(CancelRow pRow) {
      final vExit = pRow.exitDate;
      if (vExit == null) {
        return vTexts.cancelSimRowNoDate;
      }
      final vLimit = pRow.noticeLimit;
      if (vLimit == null) {
        return vTexts.cancelSimRowDate(vDate.format(vExit));
      }

      return pRow.noticeMissed
          ? vTexts.cancelSimRowMissed(vDate.format(vExit), vDate.format(vLimit))
          : vTexts.cancelSimRowOk(vDate.format(vExit), vDate.format(vLimit));
    }

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.cancelSimTitle)),
      body: ListView(
        padding: const EdgeInsets.all(8),
        children: [
          Padding(padding: const EdgeInsets.all(8), child: ExpandableText(vTexts.cancelSimHint)),
          if (vList.isEmpty)
            Padding(padding: const EdgeInsets.all(8), child: Text(vTexts.cancelSimNone)),
          for (final vItem in vList)
            CheckboxListTile(
              key: Key('cancel-sim-${vItem.id}'),
              value: _picked.contains(vItem.id),
              title: Text(vItem.name),
              subtitle: Text(formatMoney(subscriptionYearlyCents(vItem), pLanguage: vLanguage)),
              onChanged: (pOn) => setState(() {
                if (pOn ?? false) {
                  _picked.add(vItem.id);
                } else {
                  _picked.remove(vItem.id);
                }
              }),
            ),
          if (vList.isNotEmpty && _picked.isEmpty)
            Padding(
              key: const Key('cancel-sim-pick'),
              padding: const EdgeInsets.all(8),
              child: Text(vTexts.cancelSimPick),
            ),
          if (_picked.isNotEmpty)
            Card(
              key: const Key('cancel-sim-result'),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      vTexts.cancelSimYear(formatMoney(vSim.yearlyCents, pLanguage: vLanguage)),
                      style: Theme.of(pContext).textTheme.titleMedium,
                    ),
                    Text(
                      vTexts.cancelSimMonth(formatMoney(vSim.monthlyCents, pLanguage: vLanguage)),
                    ),
                    Text(
                      vTexts.cancelSimHorizon(formatMoney(vSim.horizonCents, pLanguage: vLanguage)),
                    ),
                    const SizedBox(height: 8),
                    for (final vRow in vSim.rows)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text('${vRow.item.name} : ${rowText(vRow)}'),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
