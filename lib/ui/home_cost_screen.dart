import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/home_cost.dart';
import '../logic/money.dart';
import '../state/items_controller.dart';
import '../state/home_surface_store.dart';
import '../state/settings_controller.dart';
import 'expandable_text.dart';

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
    final vResult = await showDialog<List<String>>(
      context: context,
      builder: (pDialog) => _WorkForm(year: widget.items.now.year),
    );
    if (vResult == null) {
      return;
    }
    final vNameText = vResult[0].trim();
    final vYearValue = int.tryParse(vResult[1].trim());
    final vEuros = int.tryParse(vResult[2].trim().replaceAll(RegExp(r'[\s€]'), ''));
    if (vNameText.isNotEmpty && vYearValue != null && vEuros != null) {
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

  Future<void> _askSurface(SettingsController pSettings) async {
    final vResult = await showDialog<String>(
      context: context,
      builder: (pDialog) => _SurfaceForm(current: pSettings.homeSurfaceM2),
    );
    if (vResult == null) {
      return;
    }
    await pSettings.setHomeSurface(int.tryParse(vResult.trim()));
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
        listenable: Listenable.merge([widget.items, ?vSettings]),
        builder: (pBuilder, _) {
          final vGroups = {
            for (final vItem in widget.items.items)
              if (vItem.group.isNotEmpty) vItem.group,
          }.toList()..sort();
          if (vGroups.isEmpty) {
            return Padding(
              padding: const EdgeInsets.all(16),
              child: ExpandableText(vTexts.homeCostNoGroup),
            );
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
              if (vSettings != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: const Key('home-surface'),
                    onPressed: () => _askSurface(vSettings),
                    icon: const Icon(Icons.square_foot),
                    label: Text(
                      vSettings.homeSurfaceM2 == 0
                          ? vTexts.homeSurfaceSet
                          : vTexts.homeSurfaceValue(vSettings.homeSurfaceM2),
                    ),
                  ),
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
                      if (vSettings != null &&
                          costPerSquareMeterCents(vYear.totalCents, vSettings.homeSurfaceM2) !=
                              null)
                        Text(
                          vTexts.homeCostPerM2(
                            money(
                              costPerSquareMeterCents(vYear.totalCents, vSettings.homeSurfaceM2)!,
                            ),
                          ),
                          key: Key('home-m2-${vYear.year}'),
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
                child: ExpandableText(
                  vTexts.equipmentHint,
                  style: Theme.of(pContext).textTheme.bodySmall,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Boîte de saisie d'un travail à prévoir : ses champs vivent et se libèrent avec elle.
class _WorkForm extends StatefulWidget {
  const _WorkForm({required this.year});

  final int year;

  @override
  State<_WorkForm> createState() => _WorkFormState();
}

class _WorkFormState extends State<_WorkForm> {
  final _name = TextEditingController();
  late final _year = TextEditingController(text: widget.year.toString());
  final _estimate = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _year.dispose();
    _estimate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.homeWorkAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('work-name'),
              controller: _name,
              decoration: InputDecoration(labelText: vTexts.homeWorkName),
            ),
            TextField(
              key: const Key('work-year'),
              controller: _year,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.homeWorkYear),
            ),
            TextField(
              key: const Key('work-estimate'),
              controller: _estimate,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: vTexts.homeWorkEstimate),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('work-save'),
          onPressed: () => Navigator.of(pContext).pop([_name.text, _year.text, _estimate.text]),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}

/// Boîte de saisie de la surface : son champ vit et se libère avec elle.
class _SurfaceForm extends StatefulWidget {
  const _SurfaceForm({required this.current});

  final int current;

  @override
  State<_SurfaceForm> createState() => _SurfaceFormState();
}

class _SurfaceFormState extends State<_SurfaceForm> {
  late final _field = TextEditingController(
    text: widget.current == 0 ? '' : widget.current.toString(),
  );

  @override
  void dispose() {
    _field.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.homeSurfaceSet),
      content: TextField(
        key: const Key('home-surface-field'),
        controller: _field,
        keyboardType: TextInputType.number,
        decoration: InputDecoration(suffixText: vTexts.homeSurfaceUnit),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('home-surface-save'),
          onPressed: () => Navigator.of(pContext).pop(_field.text),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
