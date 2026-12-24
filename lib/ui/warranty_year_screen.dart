import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/warranty_year.dart';
import '../state/items_controller.dart';

/// Les garanties de l'année, mois par mois : une pastille chiffrée par mois, la liste dessous.
/// Les garanties déjà finies sont grisées, celles qui finissent dans moins de 30 jours en orange.
class WarrantyYearScreen extends StatefulWidget {
  const WarrantyYearScreen({super.key, required this.items});

  final ItemsController items;

  @override
  State<WarrantyYearScreen> createState() => _WarrantyYearScreenState();
}

class _WarrantyYearScreenState extends State<WarrantyYearScreen> {
  late int _year = widget.items.now.year;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vTheme = Theme.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vMonth = DateFormat.MMM(vLanguage);
    final vDay = DateFormat.MMMd(vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.warrantyYearTitle)),
      body: ListenableBuilder(
        listenable: widget.items,
        builder: (pContext, _) {
          final vEndings = warrantiesEndingIn(widget.items.items, _year, widget.items.now);
          final vCounts = warrantyCountsByMonth(vEndings);

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 32),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    key: const Key('warranty-previous'),
                    tooltip: vTexts.receiptsPreviousYear,
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setState(() => _year--),
                  ),
                  Text(vTexts.receiptsOfYear(_year), style: vTheme.textTheme.titleMedium),
                  IconButton(
                    key: const Key('warranty-next'),
                    tooltip: vTexts.receiptsNextYear,
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => setState(() => _year++),
                  ),
                ],
              ),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (var vIndex = 0; vIndex < 12; vIndex++)
                    Chip(
                      key: Key('warranty-month-$vIndex'),
                      label: Text(
                        '${vMonth.format(DateTime(_year, vIndex + 1))} ${vCounts[vIndex]}',
                      ),
                      backgroundColor: vCounts[vIndex] == 0
                          ? null
                          : vTheme.colorScheme.secondaryContainer,
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (vEndings.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(vTexts.warrantyYearEmpty, key: const Key('warranty-empty')),
                ),
              for (final vEnding in vEndings)
                ListTile(
                  key: Key('warranty-${vEnding.item.id}'),
                  leading: Icon(
                    vEnding.daysLeft < 0 ? Icons.history : Icons.shield_outlined,
                    color: vEnding.daysLeft < 0
                        ? vTheme.disabledColor
                        : vEnding.daysLeft <= 30
                        ? Colors.orange
                        : null,
                  ),
                  title: Text(vEnding.item.name),
                  subtitle: Text(vDay.format(vEnding.end)),
                  trailing: vEnding.daysLeft < 0
                      ? null
                      : Text(vTexts.warrantyYearDaysLeft(vEnding.daysLeft)),
                ),
            ],
          );
        },
      ),
    );
  }
}
