import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/home_cost.dart';
import '../logic/money.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';

/// « Ce que ma maison coûte » : par année, ce qui revient (abonnements, contrats, entretien) et les
/// travaux à prévoir, puis les équipements qui ont un certain âge.
class HomeCostScreen extends StatefulWidget {
  const HomeCostScreen({super.key, required this.items, this.settings});

  final ItemsController items;
  final SettingsController? settings;

  @override
  State<HomeCostScreen> createState() => _HomeCostScreenState();
}

class _HomeCostScreenState extends State<HomeCostScreen> {
  String? _group;

  Future<void> _addWork() async {
    final vSettings = widget.settings;
    if (vSettings == null) {
      return;
    }
    final vTexts = AppLocalizations.of(context);
    final vName = TextEditingController();
    final vYear = TextEditingController(text: widget.items.now.year.toString());
    final vEstimate = TextEditingController();
    final vOk = await showDialog<bool>(
      context: context,
      builder: (pDialog) => AlertDialog(
        title: Text(vTexts.homeWorkAdd),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('work-name'),
                controller: vName,
                decoration: InputDecoration(labelText: vTexts.homeWorkName),
              ),
              TextField(
                key: const Key('work-year'),
                controller: vYear,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: vTexts.homeWorkYear),
              ),
              TextField(
                key: const Key('work-estimate'),
                controller: vEstimate,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: vTexts.homeWorkEstimate),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(pDialog).pop(false),
            child: Text(vTexts.cancel),
          ),
          FilledButton(
            key: const Key('work-save'),
            onPressed: () => Navigator.of(pDialog).pop(true),
            child: Text(vTexts.save),
          ),
        ],
      ),
    );
    final vNameText = vName.text.trim();
    final vYearValue = int.tryParse(vYear.text.trim());
    final vEuros = int.tryParse(vEstimate.text.trim().replaceAll(RegExp(r'[\s€]'), ''));
    vName.dispose();
    vYear.dispose();
    vEstimate.dispose();
    if ((vOk ?? false) && vNameText.isNotEmpty && vYearValue != null && vEuros != null) {
      await vSettings.setHomeWork(
        HomeWork(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          name: vNameText,
          year: vYearValue,
          estimateCents: vEuros * 100,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vSettings = widget.settings;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.homeCostTitle)),
      floatingActionButton: vSettings == null
          ? null
          : FloatingActionButton.extended(
              key: const Key('work-add'),
              onPressed: _addWork,
              icon: const Icon(Icons.add),
              label: Text(vTexts.homeWorkAdd),
            ),
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.items, if (vSettings != null) vSettings]),
        builder: (pBuilder, _) {
          final vGroups =
              {
                for (final vItem in widget.items.items)
                  if (vItem.group.isNotEmpty) vItem.group,
              }.toList()..sort();
          if (vGroups.isEmpty) {
            return Padding(padding: const EdgeInsets.all(16), child: Text(vTexts.homeCostNoGroup));
          }
          final vGroup = vGroups.contains(_group)
              ? _group!
              : vGroups.firstWhere(
                  (pName) => pName.toLowerCase().contains('maison'),
                  orElse: () => vGroups.first,
                );
          final vNow = widget.items.now;
          final vYears = homeYears(
            widget.items.items,
            vSettings?.homeWorks ?? const [],
            vGroup,
            vNow,
          );
          final vMinYears = vSettings?.equipmentYears ?? 10;
          final vAged = agedEquipment(widget.items.items, vGroup, vNow, pMinYears: vMinYears);

          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 88),
            children: [
              Wrap(
                spacing: 8,
                children: [
                  for (final vName in vGroups)
                    ChoiceChip(
                      key: Key('home-group-$vName'),
                      label: Text(vName),
                      selected: vName == vGroup,
                      onSelected: (_) => setState(() => _group = vName),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              for (final vYear in vYears)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        vTexts.homeCostYear(
                          vYear.year.toString(),
                          money(vYear.recurringCents),
                          money(vYear.worksCents),
                          money(vYear.totalCents),
                        ),
                        key: Key('home-year-${vYear.year}'),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      for (final vWork in vYear.works)
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                vTexts.homeWorkRow(vWork.name, money(vWork.estimateCents)),
                              ),
                            ),
                            if (vSettings != null)
                              IconButton(
                                key: Key('work-delete-${vWork.id}'),
                                tooltip: vTexts.deleteItem,
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () => vSettings.removeHomeWork(vWork.id),
                              ),
                          ],
                        ),
                    ],
                  ),
                ),
              const Divider(),
              Text(vTexts.equipmentTitle, style: Theme.of(pContext).textTheme.titleMedium),
              if (vSettings != null)
                Wrap(
                  spacing: 8,
                  children: [
                    for (final vYears in const [5, 10, 15])
                      ChoiceChip(
                        key: Key('equipment-years-$vYears'),
                        label: Text(vTexts.equipmentThreshold(vYears)),
                        selected: vMinYears == vYears,
                        onSelected: (_) => vSettings.setEquipmentYears(vYears),
                      ),
                  ],
                ),
              if (vAged.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(vTexts.equipmentNone, key: const Key('equipment-none')),
                ),
              for (final vOne in vAged)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    vTexts.equipmentRow(vOne.name, vOne.purchased.year.toString(), vOne.years),
                    key: Key('equipment-${vOne.name}'),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(vTexts.equipmentHint, style: Theme.of(pContext).textTheme.bodySmall),
              ),
            ],
          );
        },
      ),
    );
  }
}
