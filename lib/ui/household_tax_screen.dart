import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/household_tax.dart';
import '../logic/item.dart';
import '../logic/papers.dart';
import '../logic/rental_reminder.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import 'theme.dart';

/// Impôts du foyer : le calendrier fiscal de l'année selon la zone du département, les dates à
/// poser dans les échéances d'un toucher, et les dossiers à qui manque l'avis d'impôt de l'année.
class HouseholdTaxScreen extends StatelessWidget {
  const HouseholdTaxScreen({
    super.key,
    required this.items,
    required this.settings,
    this.papers,
  });

  final ItemsController items;
  final SettingsController settings;

  /// Dossiers de papiers, pour les avis d'impôt manquants ; sans eux, la rubrique n'apparaît pas.
  final PapersController? papers;

  static String eventLabel(AppLocalizations pTexts, TaxEvent pEvent) => switch (pEvent.kind) {
    TaxEventKind.declaration => pTexts.taxDeclaration,
    TaxEventKind.incomeNotice => pTexts.taxIncomeNotice,
    TaxEventKind.incomeBalance => pTexts.taxIncomeBalance(pEvent.part ?? 1),
    TaxEventKind.propertyNotice => pTexts.taxPropertyNotice,
    TaxEventKind.propertyDeadline => pTexts.taxPropertyDeadline,
  };

  static IconData eventIcon(TaxEventKind pKind) => switch (pKind) {
    TaxEventKind.declaration => Icons.edit_document,
    TaxEventKind.incomeNotice || TaxEventKind.propertyNotice => Icons.mark_email_unread_outlined,
    TaxEventKind.incomeBalance => Icons.payments_outlined,
    TaxEventKind.propertyDeadline => Icons.home_work_outlined,
  };

  /// Pose une date dans les échéances : un entretien de chaque année, prévenu 15 et 3 jours avant.
  Future<void> _addReminder(BuildContext pContext, AppLocalizations pTexts, TaxEvent pEvent) async {
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vName = eventLabel(pTexts, pEvent);
    if (items.items.any((pItem) => pItem.name == vName)) {
      vMessenger.showSnackBar(SnackBar(content: Text(pTexts.taxAlready(vName))));

      return;
    }
    var vNext = pEvent.date;
    while (vNext.isBefore(items.now)) {
      vNext = DateTime(vNext.year + 1, vNext.month, vNext.day);
    }
    await items.save(
      JalonItem(
        id: items.newId(),
        family: DueFamily.upkeep,
        name: vName,
        note: pTexts.taxReminderNote,
        everyMonths: 12,
        remindDays: const [15, 3],
        history: [DoneEntry(date: DateTime(vNext.year - 1, vNext.month, vNext.day))],
      ),
    );
    vMessenger.showSnackBar(SnackBar(content: Text(pTexts.taxAdded(vName))));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vColors = JalonColors.of(pContext);
    final vDate = DateFormat.yMMMMd(Localizations.localeOf(pContext).toString());

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.taxTitle)),
      body: ListenableBuilder(
        listenable: Listenable.merge([settings, items, ?papers]),
        builder: (pBuilder, _) {
          final vZone = settings.taxZone;
          final vNow = items.now;
          final vToday = DateTime(vNow.year, vNow.month, vNow.day);

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            children: [
              Text(vTexts.taxIntro),
              const SizedBox(height: 12),
              Text(vTexts.taxZoneLabel, style: Theme.of(pContext).textTheme.titleSmall),
              const SizedBox(height: 4),
              Wrap(
                spacing: 8,
                children: [
                  for (final (vChoice, vLabel) in [
                    (DeclarationZone.first, vTexts.rentalZoneFirst),
                    (DeclarationZone.second, vTexts.rentalZoneSecond),
                    (DeclarationZone.third, vTexts.rentalZoneThird),
                  ])
                    ChoiceChip(
                      key: Key('tax-zone-${vChoice.name}'),
                      label: Text(vLabel),
                      selected: vZone == vChoice,
                      onSelected: (_) => settings.setTaxZone(vChoice),
                    ),
                ],
              ),
              if (vZone != null) ...[
                const SizedBox(height: 16),
                Text(
                  vTexts.taxCalendarTitle(vNow.year),
                  style: Theme.of(pContext).textTheme.titleMedium,
                ),
                for (final vEvent in taxCalendar(vNow.year, vZone))
                  ListTile(
                    key: Key('tax-${vEvent.kind.name}-${vEvent.part ?? 0}'),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      eventIcon(vEvent.kind),
                      color: vEvent.date.isBefore(vToday) ? vColors.muted : vColors.subscription,
                    ),
                    title: Text(eventLabel(vTexts, vEvent)),
                    subtitle: Text(vDate.format(vEvent.date)),
                    enabled: !vEvent.date.isBefore(vToday),
                    trailing: vEvent.kind == TaxEventKind.incomeBalance && (vEvent.part ?? 1) > 1
                        ? null
                        : IconButton(
                            key: Key('tax-add-${vEvent.kind.name}'),
                            tooltip: vTexts.taxAddReminder,
                            icon: const Icon(Icons.alarm_add_outlined),
                            onPressed: () => _addReminder(pContext, vTexts, vEvent),
                          ),
                  ),
                Text(vTexts.taxDatesHint, style: Theme.of(pContext).textTheme.bodySmall),
                if (papers case final PapersController vPapers) ...[
                  const SizedBox(height: 16),
                  Text(vTexts.taxMissingTitle, style: Theme.of(pContext).textTheme.titleMedium),
                  ..._missing(pContext, vTexts, vPapers, vZone),
                ],
              ],
            ],
          );
        },
      ),
    );
  }

  List<Widget> _missing(
    BuildContext pContext,
    AppLocalizations pTexts,
    PapersController pPapers,
    DeclarationZone pZone,
  ) {
    final vMissing = missingTaxNotices(pPapers.folders, pPapers.data.papers, items.now, pZone);
    if (vMissing.isEmpty) {
      return [
        ListTile(
          key: const Key('tax-missing-none'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.check_circle_outline),
          title: Text(pTexts.taxMissingNone),
        ),
      ];
    }

    return [
      for (final vFolder in vMissing)
        ListTile(
          key: Key('tax-missing-${vFolder.id}'),
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.priority_high, color: Theme.of(pContext).colorScheme.error),
          title: Text(vFolder.name),
          subtitle: Text(pTexts.taxMissingLine(items.now.year)),
          trailing: TextButton(
            key: Key('tax-noted-${vFolder.id}'),
            onPressed: () => pPapers.addPaper(
              vFolder.id,
              PaperKind.taxNotice,
              DateTime(items.now.year),
            ),
            child: Text(pTexts.taxNoted),
          ),
        ),
    ];
  }
}
