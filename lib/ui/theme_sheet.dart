import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/appearance.dart';
import '../logic/due.dart';
import '../logic/money.dart';
import '../state/big_payment_store.dart';
import '../state/settings_controller.dart';
import 'due_text.dart';

/// Feuille du choix du thème : celui du téléphone, clair ou sombre.
Future<void> showThemeSheet(BuildContext pContext, SettingsController pSettings) {
  final vTexts = AppLocalizations.of(pContext);
  final vLabels = {
    ThemeMode.system: vTexts.themeSystem,
    ThemeMode.light: vTexts.themeLight,
    ThemeMode.dark: vTexts.themeDark,
  };

  return showModalBottomSheet<void>(
    context: pContext,
    builder: (pSheetContext) => SafeArea(
      child: ListenableBuilder(
        listenable: pSettings,
        builder: (pBuilderContext, _) => RadioGroup<ThemeMode>(
          groupValue: pSettings.themeMode,
          onChanged: (pMode) {
            if (pMode != null) {
              pSettings.setThemeMode(pMode);
            }
          },
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    vTexts.themeTitle,
                    style: Theme.of(pSheetContext).textTheme.titleMedium,
                  ),
                ),
                for (final vEntry in vLabels.entries)
                  RadioListTile<ThemeMode>(value: vEntry.key, title: Text(vEntry.value)),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    vTexts.textSizeTitle,
                    style: Theme.of(pSheetContext).textTheme.titleMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final vScale in textScales)
                        ChoiceChip(
                          key: Key('text-scale-${(vScale * 100).round()}'),
                          label: Text(vTexts.textSizeOption((vScale * 100).round())),
                          selected: pSettings.textScale == vScale,
                          onSelected: (_) => pSettings.setTextScale(vScale),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    vTexts.languageTitle,
                    style: Theme.of(pSheetContext).textTheme.titleMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final (vCode, vLabel) in [
                        ('system', vTexts.languageSystem),
                        ('fr', vTexts.languageFrench),
                        ('en', vTexts.languageEnglish),
                      ])
                        ChoiceChip(
                          key: Key('language-$vCode'),
                          label: Text(vLabel),
                          selected: pSettings.language == vCode,
                          onSelected: (_) => pSettings.setLanguage(vCode),
                        ),
                    ],
                  ),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    vTexts.notifyTitle,
                    style: Theme.of(pSheetContext).textTheme.titleMedium,
                  ),
                ),
                for (final vFamily in DueFamily.values)
                  SwitchListTile(
                    key: Key('notify-${vFamily.name}'),
                    title: Text(familyLabel(vTexts, vFamily)),
                    value: !pSettings.mutedFamilies.contains(vFamily),
                    onChanged: (pOn) => pSettings.setFamilyMuted(vFamily, pMuted: !pOn),
                  ),
                ListTile(
                  key: const Key('pause-pick'),
                  leading: const Icon(Icons.beach_access_outlined),
                  title: Text(vTexts.pauseTitle),
                  subtitle: Text(
                    pSettings.pausedUntil == null
                        ? vTexts.pauseNone
                        : vTexts.pauseUntil(
                            DateFormat.yMMMd(
                              Localizations.localeOf(pSheetContext).toString(),
                            ).format(pSettings.pausedUntil!),
                          ),
                  ),
                  trailing: pSettings.pausedUntil == null
                      ? null
                      : IconButton(
                          key: const Key('pause-clear'),
                          icon: const Icon(Icons.close),
                          tooltip: vTexts.pauseClear,
                          onPressed: () => pSettings.setPausedUntil(null),
                        ),
                  onTap: () async {
                    final vNow = DateTime.now();
                    final vDay = await showDatePicker(
                      context: pSheetContext,
                      initialDate: pSettings.pausedUntil ?? vNow.add(const Duration(days: 7)),
                      firstDate: vNow,
                      lastDate: DateTime(vNow.year + 2, vNow.month, vNow.day),
                    );
                    if (vDay != null) {
                      await pSettings.setPausedUntil(vDay);
                    }
                  },
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    vTexts.reminderHourTitle,
                    style: Theme.of(pSheetContext).textTheme.titleMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final vHour in const [8, 9, 12, 18])
                        ChoiceChip(
                          key: Key('reminder-hour-$vHour'),
                          label: Text(vTexts.reminderHourOption(vHour)),
                          selected: pSettings.reminderHour == vHour,
                          onSelected: (_) => pSettings.setReminderHour(vHour),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    vTexts.reminderHourFamilyTitle,
                    style: Theme.of(pSheetContext).textTheme.titleSmall,
                  ),
                ),
                for (final vFamily in DueFamily.values)
                  ListTile(
                    key: Key('family-hour-${vFamily.name}'),
                    title: Text(familyLabel(vTexts, vFamily)),
                    trailing: DropdownButton<int?>(
                      key: Key('family-hour-pick-${vFamily.name}'),
                      value: pSettings.familyHours[vFamily],
                      items: [
                        DropdownMenuItem<int?>(
                          value: null,
                          child: Text(vTexts.reminderHourFamilyDefault),
                        ),
                        for (final vHour in const [7, 8, 9, 12, 18, 20])
                          DropdownMenuItem<int?>(
                            value: vHour,
                            child: Text(vTexts.reminderHourOption(vHour)),
                          ),
                      ],
                      onChanged: (pHour) => pSettings.setFamilyHour(vFamily, pHour),
                    ),
                  ),
                ListTile(
                  key: const Key('big-payment'),
                  title: Text(vTexts.bigPaymentTitle),
                  trailing: DropdownButton<int>(
                    key: const Key('big-payment-pick'),
                    value: bigPaymentChoices.contains(pSettings.bigPaymentCents)
                        ? pSettings.bigPaymentCents
                        : 0,
                    items: [
                      for (final vCents in bigPaymentChoices)
                        DropdownMenuItem<int>(
                          value: vCents,
                          child: Text(
                            vCents == 0
                                ? vTexts.bigPaymentOff
                                : vTexts.bigPaymentFrom(
                                    formatMoney(
                                      vCents,
                                      pLanguage: Localizations.localeOf(pSheetContext).languageCode,
                                    ),
                                  ),
                          ),
                        ),
                    ],
                    onChanged: (pCents) => pSettings.setBigPaymentCents(pCents ?? 0),
                  ),
                ),
                const Divider(),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    vTexts.followUpTitle,
                    style: Theme.of(pSheetContext).textTheme.titleMedium,
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final vDays in const [7, 15, 30])
                        ChoiceChip(
                          key: Key('followup-$vDays'),
                          label: Text(vTexts.followUpOption(vDays)),
                          selected: pSettings.followUpDays == vDays,
                          onSelected: (_) => pSettings.setFollowUpDays(vDays),
                        ),
                    ],
                  ),
                ),
                SwitchListTile(
                  key: const Key('followup-notify'),
                  title: Text(vTexts.followUpNotifyTitle),
                  value: pSettings.followUpNotify,
                  onChanged: (pOn) => pSettings.setFollowUpNotify(pOn: pOn),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
