import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/due.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import '../state/items_controller.dart';
import 'due_text.dart';
import 'family_shape.dart';
import 'item_detail_screen.dart';
import 'theme.dart';

/// Détail d'une échéance au kilomètre : ce qui reste, ou ce qui est dépassé.
String _mileageText(AppLocalizations pTexts, String pFamily, JalonItem pItem, String pLanguage) {
  final vLeft = kmRemaining(pItem) ?? 0;
  final vKm = NumberFormat.decimalPattern(pLanguage).format(vLeft.abs());

  return vLeft >= 0 ? pTexts.dueRowKmLeft(pFamily, vKm) : pTexts.dueRowKmOver(pFamily, vKm);
}

/// Ligne d'une échéance : famille, nom, détail, et écart en jours ; ouvre la fiche.
class DueRow extends StatelessWidget {
  const DueRow({super.key, required this.items, required this.event, this.compact = false});

  final ItemsController items;
  final DueEvent event;

  /// Sans pastille de famille, pour tenir dans une carte étroite : le nom ne se coupe plus en deux.
  final bool compact;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vItem = event.item;
    final vFamily = familyLabel(vTexts, vItem.family);
    final vSubtitle = switch (event.kind) {
      DueKind.renewal => vTexts.dueRowRenewal(
        vFamily,
        formatMoney(vItem.amountCents ?? 0, pLanguage: vLanguage),
      ),
      DueKind.notice => vTexts.dueRowNotice(vFamily),
      DueKind.maintenance => vTexts.dueRowEvery(vFamily, vItem.everyMonths ?? 0),
      DueKind.expiry => vTexts.dueRowExpiry(vFamily),
      DueKind.endOfLife => vTexts.dueRowEndOfLife(vFamily),
      DueKind.promoEnd => vTexts.dueRowPromoEnd(vFamily),
      DueKind.mileage => _mileageText(vTexts, vFamily, vItem, vLanguage),
    };

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: compact ? null : FamilyMark(family: vItem.family),
      title: Text(vItem.name),
      subtitle: Text(vSubtitle, style: TextStyle(color: vColors.muted)),
      trailing: Text(
        dueLabel(vTexts, daysUntil(event.date, items.now)),
        style: Theme.of(pContext).textTheme.titleMedium,
      ),
      onTap: () => Navigator.of(pContext).push(
        MaterialPageRoute<void>(
          builder: (_) => ItemDetailScreen(items: items, id: vItem.id),
        ),
      ),
    );
  }
}

class StoppedRow extends StatelessWidget {
  const StoppedRow({super.key, required this.items, required this.item});

  final ItemsController items;
  final JalonItem item;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: FamilyMark(family: item.family),
      title: Text(item.name, style: TextStyle(color: vColors.muted)),
      subtitle: Text(stoppedLabel(vTexts, item.family), style: TextStyle(color: vColors.muted)),
      onTap: () => Navigator.of(pContext).push(
        MaterialPageRoute<void>(
          builder: (_) => ItemDetailScreen(items: items, id: item.id),
        ),
      ),
    );
  }
}
