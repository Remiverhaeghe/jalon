import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/car_log.dart';
import '../logic/money.dart';
import '../logic/text_pdf.dart';
import '../logic/papers.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'borne_mark.dart';
import 'car_screen.dart';
import 'paper_shelf.dart';

/// Une ligne du carnet en texte : « 12 mars 2026 : Vidange, 85 000 km, 120,00 € ».
String logLine(AppLocalizations pTexts, String pLanguage, LogEntry pEntry) {
  final vParts = [
    pEntry.itemName,
    if (pEntry.km != null) pTexts.carLogKm(pEntry.km!),
    if (pEntry.costCents != null) formatMoney(pEntry.costCents!, pLanguage: pLanguage),
  ];

  return '${DateFormat.yMMMMd(pLanguage).format(pEntry.date)} : ${vParts.join(', ')}';
}

/// Carnet d'entretien d'un groupe (une voiture, la maison) : les passages faits, le coût noté et les
/// kilomètres parcourus, à partager en PDF.
class CarLogScreen extends StatefulWidget {
  const CarLogScreen({
    super.key,
    required this.items,
    this.settings,
    this.papers,
    this.sharer = const SystemFileSharer(),
  });

  final ItemsController items;

  /// Papiers, pour montrer en haut la carte grise et les contrôles techniques gardés.
  final PapersController? papers;

  /// Réglages, où vivent les voitures ; sans eux, pas de bouton des voitures.
  final SettingsController? settings;
  final FileSharer sharer;

  @override
  State<CarLogScreen> createState() => _CarLogScreenState();
}

class _CarLogScreenState extends State<CarLogScreen> {
  String? _group;

  Future<void> _export(AppLocalizations pTexts, String pLanguage, MaintenanceLog pLog) async {
    final vLines = [
      pTexts.carLogTotal(formatMoney(pLog.totalCents, pLanguage: pLanguage)),
      if (pLog.kmSpan != null) pTexts.carLogSpan(pLog.kmSpan!),
      '',
      for (final vEntry in pLog.entries) logLine(pTexts, pLanguage, vEntry),
    ];
    final vBytes = await buildTextPdf('${pTexts.carLogTitle} : ${pLog.group}', vLines);
    await widget.sharer.shareBytes('carnet-entretien.pdf', vBytes, pMime: 'application/pdf');
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.carLogTitle),
        actions: [
          if (widget.settings case final SettingsController vSettings)
            IconButton(
              key: const Key('open-cars'),
              tooltip: vTexts.carsOpen,
              icon: const Icon(Icons.directions_car_outlined),
              onPressed: () => Navigator.of(pContext).push(
                MaterialPageRoute<void>(
                  builder: (_) => CarScreen(settings: vSettings, items: widget.items),
                ),
              ),
            ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.items,
        builder: (pBuilder, _) {
          final vGroups = groupsWithUpkeep(widget.items.items);
          final vShelf = widget.papers == null
              ? null
              : Padding(
                  padding: const EdgeInsets.all(8),
                  child: PaperShelf(
                    papers: widget.papers!,
                    kinds: const {PaperKind.carPaper, PaperKind.carInsurance},
                  ),
                );
          if (vGroups.isEmpty) {
            return Column(
              children: [
                ?vShelf,
                Expanded(
                  child: EmptyNote(
                    text: vTexts.carLogEmpty,
                    icon: Icons.directions_car_outlined,
                    family: DueFamily.upkeep,
                  ),
                ),
              ],
            );
          }
          final vGroup = vGroups.contains(_group) ? _group! : vGroups.first;
          final vLog = maintenanceLog(widget.items.items, vGroup);

          return ListView(
            padding: const EdgeInsets.all(8),
            children: [
              ?vShelf,
              Wrap(
                spacing: 8,
                children: [
                  for (final vName in vGroups)
                    ChoiceChip(
                      key: Key('car-group-$vName'),
                      label: Text(vName),
                      selected: vName == vGroup,
                      onSelected: (_) => setState(() => _group = vName),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                vTexts.carLogTotal(formatMoney(vLog.totalCents, pLanguage: vLanguage)),
                key: const Key('car-total'),
              ),
              if (vLog.kmSpan != null)
                Text(vTexts.carLogSpan(vLog.kmSpan!), key: const Key('car-span')),
              const SizedBox(height: 8),
              if (vLog.entries.isEmpty) Text(vTexts.carLogNoEntry),
              for (final vEntry in vLog.entries)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(logLine(vTexts, vLanguage, vEntry)),
                ),
              if (vLog.entries.isNotEmpty)
                FilledButton.icon(
                  key: const Key('car-export'),
                  onPressed: () => _export(vTexts, vLanguage, vLog),
                  icon: const Icon(Icons.picture_as_pdf_outlined),
                  label: Text(vTexts.carLogExport),
                ),
            ],
          );
        },
      ),
    );
  }
}
