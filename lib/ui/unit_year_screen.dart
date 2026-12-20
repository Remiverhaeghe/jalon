import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/money.dart';
import '../logic/unit_year_recap.dart';
import '../state/settings_controller.dart';
import 'borne_mark.dart';

/// Bilan d'une année par logement loué : loyers, dépenses et solde, pour voir lequel rapporte.
class UnitYearScreen extends StatefulWidget {
  const UnitYearScreen({super.key, required this.settings, this.clock = DateTime.now});

  final SettingsController settings;
  final DateTime Function() clock;

  @override
  State<UnitYearScreen> createState() => _UnitYearScreenState();
}

class _UnitYearScreenState extends State<UnitYearScreen> {
  late int _year = widget.clock().year;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.unitYearTitle)),
      body: ListenableBuilder(
        listenable: widget.settings,
        builder: (pContext, _) {
          final vRecaps = unitYearRecaps(widget.settings.rental, _year);
          if (vRecaps.isEmpty) {
            return EmptyNote(
              text: vTexts.unitYearEmpty,
              icon: Icons.real_estate_agent_outlined,
              family: DueFamily.warranty,
            );
          }

          return ListView(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    key: const Key('unit-year-previous'),
                    tooltip: vTexts.receiptsPreviousYear,
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setState(() => _year--),
                  ),
                  Text(vTexts.unitYearOf(_year), style: Theme.of(pContext).textTheme.titleMedium),
                  IconButton(
                    key: const Key('unit-year-next'),
                    tooltip: vTexts.receiptsNextYear,
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => setState(() => _year++),
                  ),
                ],
              ),
              for (final vRecap in vRecaps)
                ListTile(
                  key: Key('unit-year-${vRecap.unit.id}'),
                  title: Text(vRecap.unit.name),
                  subtitle: Text(
                    vTexts.unitYearLine(
                      money(vRecap.rentsCents),
                      money(vRecap.expensesCents),
                      money(vRecap.netCents),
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
