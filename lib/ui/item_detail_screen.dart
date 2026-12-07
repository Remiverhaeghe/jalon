import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import '../state/items_controller.dart';
import 'due_text.dart';
import 'family_shape.dart';
import 'item_form_screen.dart';
import 'theme.dart';

/// Fiche d'un élément : ses données, et de quoi le modifier, l'arrêter ou le supprimer.
class ItemDetailScreen extends StatelessWidget {
  const ItemDetailScreen({super.key, required this.items, required this.id});

  final ItemsController items;
  final String id;

  Future<void> _confirmDelete(BuildContext pContext, JalonItem pItem) async {
    final vTexts = AppLocalizations.of(pContext);
    final vNavigator = Navigator.of(pContext);
    final vSure = await showDialog<bool>(
      context: pContext,
      builder: (pDialogContext) => AlertDialog(
        title: Text(vTexts.deleteConfirmTitle),
        content: Text(vTexts.deleteConfirmBody(pItem.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(pDialogContext).pop(false),
            child: Text(vTexts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(pDialogContext).pop(true),
            child: Text(vTexts.deleteItem),
          ),
        ],
      ),
    );
    if (vSure ?? false) {
      await items.remove(pItem.id);
      vNavigator.pop();
    }
  }

  @override
  Widget build(BuildContext pContext) {
    return ListenableBuilder(
      listenable: items,
      builder: (pBuilderContext, _) {
        final vItem = items.byId(id);
        if (vItem == null) {
          return const Scaffold();
        }

        return _content(pBuilderContext, vItem);
      },
    );
  }

  Widget _content(BuildContext pContext, JalonItem pItem) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);
    final vLocale = Localizations.localeOf(pContext);
    final vLanguage = vLocale.languageCode;
    final vDate = DateFormat.yMMMMd(vLocale.toString());
    final vNext = nextRenewal(pItem, items.now);
    final vEnd = vNext == null || pItem.noticeDays == null
        ? null
        : DateTime(vNext.year, vNext.month, vNext.day - pItem.noticeDays!);

    return Scaffold(
      appBar: AppBar(title: Text(pItem.name)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                FamilyMark(family: pItem.family),
                const SizedBox(width: 8),
                Text(familyLabel(vTexts, pItem.family)),
                if (pItem.stopped) ...[
                  const SizedBox(width: 12),
                  Text(vTexts.stoppedBadge, style: TextStyle(color: vColors.muted)),
                ],
              ],
            ),
            const SizedBox(height: 16),
            if (pItem.amountCents != null)
              _Fact(
                label: vTexts.factAmount,
                value:
                    '${formatMoney(pItem.amountCents!, pLanguage: vLanguage)}'
                    '${pItem.period == null ? '' : ' · ${periodLabel(vTexts, pItem.period!)}'}',
              ),
            if (yearlyCents([pItem]) > 0)
              _Fact(
                label: vTexts.factYearly,
                value: formatMoney(yearlyCents([pItem]), pLanguage: vLanguage),
              ),
            if (vNext != null && !pItem.stopped)
              _Fact(label: vTexts.factRenewal, value: vDate.format(vNext)),
            if (vEnd != null && !pItem.stopped)
              _Fact(label: vTexts.factNotice, value: vDate.format(vEnd)),
            _Fact(
              label: vTexts.factReminders,
              value: vTexts.remindersBefore(
                pItem.remindDays.map((pDays) => vTexts.daysShort(pDays)).join(', '),
              ),
            ),
            if (pItem.note.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(pItem.note, style: TextStyle(color: vColors.muted)),
            ],
            const SizedBox(height: 24),
            FilledButton.tonal(
              onPressed: () => Navigator.of(pContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => ItemFormScreen(items: items, existing: pItem),
                ),
              ),
              child: Text(vTexts.editItem),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => items.setStopped(pItem, pStopped: !pItem.stopped),
              child: Text(pItem.stopped ? vTexts.resumeItem : vTexts.stopItem),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => _confirmDelete(pContext, pItem),
              child: Text(vTexts.deleteItem),
            ),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext pContext) {
    final vColors = JalonColors.of(pContext);

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(label, style: TextStyle(color: vColors.muted)),
          ),
          Flexible(child: Text(value, textAlign: TextAlign.end)),
        ],
      ),
    );
  }
}
