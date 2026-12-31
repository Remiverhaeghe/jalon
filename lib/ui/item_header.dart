import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/due.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import 'due_text.dart';
import 'family_shape.dart';
import 'theme.dart';

/// En-tête de la fiche d'un abonnement : le prix en grand, le prochain renouvellement avec son
/// compte à rebours, le fournisseur et le dernier jour pour résilier.
class SubscriptionHeader extends StatelessWidget {
  const SubscriptionHeader({super.key, required this.item, required this.now});

  final JalonItem item;
  final DateTime now;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);
    final vStyles = Theme.of(pContext).textTheme;
    final vLocale = Localizations.localeOf(pContext);
    final vDate = DateFormat.yMMMMd(vLocale.toString());
    final vNext = item.stopped ? null : nextRenewal(item, now);
    final vNoticeEnd = vNext == null || item.noticeDays == null
        ? null
        : DateTime(vNext.year, vNext.month, vNext.day - item.noticeDays!);
    final vSupplier = item.contact.isNotEmpty ? item.contact : item.reference;

    return Card(
      key: const Key('item-header'),
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FamilyMark(family: item.family),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    vSupplier.isEmpty ? familyLabel(vTexts, item.family) : vSupplier,
                    style: vStyles.labelLarge?.copyWith(color: vColors.muted),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (item.stopped)
                  Text(stoppedLabel(vTexts, item.family), style: vStyles.titleMedium)
                else if (vNext != null)
                  Text(
                    dueLabel(vTexts, daysUntil(vNext, now)),
                    key: const Key('item-header-days'),
                    style: vStyles.titleMedium,
                  ),
              ],
            ),
            if (item.amountCents != null) ...[
              const SizedBox(height: 8),
              Text(
                formatMoney(item.amountCents!, pLanguage: vLocale.languageCode),
                style: vStyles.headlineMedium,
              ),
              if (item.period != null)
                Text(periodLabel(vTexts, item.period!), style: TextStyle(color: vColors.muted)),
            ],
            if (vNext != null) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  const Icon(Icons.event_repeat_outlined, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(vDate.format(vNext))),
                ],
              ),
            ],
            if (vNoticeEnd != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.gavel_outlined, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(vTexts.headerCancelBefore(vDate.format(vNoticeEnd)))),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
