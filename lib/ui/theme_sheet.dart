import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/appearance.dart';
import '../logic/due.dart';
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
