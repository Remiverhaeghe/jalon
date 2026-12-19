import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import 'due_text.dart';

/// Journal des modifications d'un élément, le plus récent en haut : une icône par sujet, l'ancienne
/// valeur, la nouvelle, le jour. Replié par défaut ; absent tant que rien n'a changé.
class ItemChangesSection extends StatelessWidget {
  const ItemChangesSection({super.key, required this.item});

  final JalonItem item;

  static IconData iconOf(ItemChangeKind pKind) => switch (pKind) {
    ItemChangeKind.name => Icons.label_outline,
    ItemChangeKind.amount => Icons.euro,
    ItemChangeKind.period => Icons.event_repeat,
    ItemChangeKind.renewal => Icons.event,
    ItemChangeKind.notice => Icons.notifications_none,
    ItemChangeKind.everyMonths => Icons.update,
    ItemChangeKind.everyKm => Icons.speed,
    ItemChangeKind.stopped => Icons.toggle_on_outlined,
    ItemChangeKind.paused => Icons.pause_circle_outline,
    ItemChangeKind.done => Icons.build_circle_outlined,
  };

  static String labelOf(AppLocalizations pTexts, ItemChangeKind pKind) => switch (pKind) {
    ItemChangeKind.name => pTexts.changeName,
    ItemChangeKind.amount => pTexts.changeAmount,
    ItemChangeKind.period => pTexts.changePeriod,
    ItemChangeKind.renewal => pTexts.changeRenewal,
    ItemChangeKind.notice => pTexts.changeNotice,
    ItemChangeKind.everyMonths => pTexts.changeEveryMonths,
    ItemChangeKind.everyKm => pTexts.changeEveryKm,
    ItemChangeKind.stopped => pTexts.changeStatus,
    ItemChangeKind.paused => pTexts.changePaused,
    ItemChangeKind.done => pTexts.changeDone,
  };

  /// Une valeur brute du journal, écrite comme sur la fiche ; « aucun » quand elle est vide.
  static String valueOf(
    AppLocalizations pTexts,
    String pLocale,
    ItemChangeKind pKind,
    String? pRaw,
  ) {
    if (pRaw == null) {
      return pTexts.changeNoValue;
    }
    final vNumber = int.tryParse(pRaw);
    final vDate = dateFromJson(pRaw);

    return switch (pKind) {
      ItemChangeKind.name => pRaw,
      ItemChangeKind.amount =>
        vNumber == null ? pRaw : formatMoney(vNumber, pLanguage: pLocale.split('_').first),
      ItemChangeKind.period => _periodOf(pTexts, pRaw),
      ItemChangeKind.renewal ||
      ItemChangeKind.paused ||
      ItemChangeKind.done => vDate == null ? pRaw : DateFormat.yMMMd(pLocale).format(vDate),
      ItemChangeKind.notice => vNumber == null ? pRaw : pTexts.daysShort(vNumber),
      ItemChangeKind.everyMonths => vNumber == null ? pRaw : pTexts.everyMonthsValue(vNumber),
      ItemChangeKind.everyKm =>
        vNumber == null
            ? pRaw
            : pTexts.everyKmValue(NumberFormat.decimalPattern(pLocale).format(vNumber)),
      ItemChangeKind.stopped => pRaw == 'true' ? pTexts.changeStoppedYes : pTexts.changeStoppedNo,
    };
  }

  static String _periodOf(AppLocalizations pTexts, String pRaw) {
    for (final vPeriod in BillingPeriod.values) {
      if (vPeriod.name == pRaw) {
        return periodLabel(pTexts, vPeriod);
      }
    }

    return pRaw;
  }

  @override
  Widget build(BuildContext pContext) {
    if (item.changes.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();
    final vDay = DateFormat.yMMMd(vLocale);

    return ExpansionTile(
      key: const Key('detail-changes'),
      tilePadding: EdgeInsets.zero,
      leading: const Icon(Icons.history),
      title: Text('${vTexts.changesTitle} (${item.changes.length})'),
      children: [
        for (final vChange in item.changes.reversed)
          ListTile(
            key: Key('change-${vChange.kind.name}-${dateToJson(vChange.date)}'),
            dense: true,
            contentPadding: EdgeInsets.zero,
            leading: Icon(iconOf(vChange.kind), size: 20),
            title: Text(
              vTexts.changeValues(
                valueOf(vTexts, vLocale, vChange.kind, vChange.from),
                valueOf(vTexts, vLocale, vChange.kind, vChange.to),
              ),
            ),
            subtitle: Text('${labelOf(vTexts, vChange.kind)} · ${vDay.format(vChange.date)}'),
          ),
      ],
    );
  }
}
