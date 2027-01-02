import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/convention_rights.dart';
import '../logic/money.dart';
import '../logic/people.dart';
import '../logic/profiles.dart';
import '../logic/retirement_rules.dart';
import '../state/papers_controller.dart';
import '../state/retirement_store.dart';
import '../state/settings_controller.dart';
import 'child_vaccines_action.dart';
import 'figure_row.dart';
import 'rights_screen.dart';

/// La date de naissance de la personne concernée, lue sur sa fiche (carte d'identité), ou null.
DateTime? retirementBirthOf(SettingsController pSettings) => [
  for (final vPerson in pSettings.people)
    if (vPerson.role == PersonRole.concerned && vPerson.birthDate != null) vPerson.birthDate!,
].firstOrNull;

/// Les années qui restent avant l'âge légal de départ, ou null sans date de naissance connue.
int? retirementYearsLeft(SettingsController pSettings, DateTime pNow) {
  final vBirth = retirementBirthOf(pSettings);
  final vRule = vBirth == null ? null : retirementRuleFor(vBirth);
  if (vBirth == null || vRule == null) {
    return null;
  }
  final vYears = legalDepartureDate(vBirth, vRule).year - pNow.year;

  return vYears < 0 ? 0 : vYears;
}

final _infoRetraite = Uri.parse('https://www.info-retraite.fr/');
final _prepare = Uri.parse('https://www.service-public.gouv.fr/particuliers/vosdroits/F13890');

/// En tête de « Retraite » : l'âge légal, les trimestres et la date de départ de ta génération, puis
/// les démarches à cocher, chacune avec son lien officiel (ouvert à ta demande dans le navigateur).
class RetirementGuide extends StatelessWidget {
  const RetirementGuide({
    super.key,
    required this.settings,
    required this.now,
    this.papers,
    this.launcher = launchSource,
  });

  final SettingsController settings;

  /// Dossiers de papiers : l'échéance « demander ma retraite » s'y range ; sans eux, pas de bouton.
  final PapersController? papers;
  final DateTime now;
  final Future<bool> Function(Uri pUri) launcher;

  Future<void> _open(BuildContext pContext, Uri pUri) async {
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vFailed = AppLocalizations.of(pContext).rightSourceFailed;
    if (isSourceUri(pUri) && !await launcher(pUri)) {
      vMessenger.showSnackBar(SnackBar(content: Text(vFailed)));
    }
  }

  Future<void> _addDue(BuildContext pContext, DateTime pDue) async {
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vTexts = AppLocalizations.of(pContext);
    await addDatedTodo(
      papers!,
      Profile(id: Profile.meId, name: vTexts.profileMe),
      vTexts.retirementDueTitle,
      pDue,
    );
    vMessenger.showSnackBar(SnackBar(content: Text(vTexts.retirementDueAdded)));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();
    final vBirth = retirementBirthOf(settings);
    final vRule = vBirth == null ? null : retirementRuleFor(vBirth);
    final vDone = settings.retirementSteps;
    final vDeparture = vBirth == null || vRule == null ? null : legalDepartureDate(vBirth, vRule);
    final vFormat = DateFormat.yMMMM(vLocale);
    final vQuarters = settings.retirementQuarters;
    final vPlan = settings.retirementPlan;
    final vYears = retirementYearsLeft(settings, now);
    final vOutlook = vQuarters == null || vYears == null || vRule == null
        ? null
        : quartersOutlook(have: vQuarters, need: vRule.quarters, yearsLeft: vYears);
    String money(int pCents) =>
        formatMoney(pCents, pLanguage: Localizations.localeOf(pContext).languageCode);

    Widget step(String pId, IconData pIcon, String pLabel, Uri pLink) => CheckboxListTile(
      key: Key('retirement-step-$pId'),
      secondary: IconButton(
        key: Key('retirement-link-$pId'),
        icon: const Icon(Icons.open_in_new),
        tooltip: vTexts.retirementOpenLink,
        onPressed: () => _open(pContext, pLink),
      ),
      title: Text(pLabel),
      value: vDone.contains(pId),
      onChanged: (pOn) => settings.setRetirementStep(pId, pDone: pOn ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (vRule == null || vDeparture == null)
          ListTile(
            key: const Key('retirement-no-birth'),
            leading: const Icon(Icons.cake_outlined),
            title: Text(vTexts.retirementNoBirth),
            contentPadding: EdgeInsets.zero,
          )
        else ...[
          FigureRow(
            key: const Key('retirement-rule'),
            figures: [
              Figure(
                label: vTexts.retirementAgeLegal,
                value: vRule.ageRestMonths == 0
                    ? vTexts.retirementAgeYears(vRule.ageYears)
                    : vTexts.retirementAgeYearsMonths(vRule.ageYears, vRule.ageRestMonths),
              ),
              Figure(label: vTexts.retirementQuarters, value: '${vRule.quarters}'),
              Figure(label: vTexts.retirementDepart, value: vFormat.format(vDeparture)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(Icons.rule_folder_outlined, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(vTexts.retirementSourceNote)),
              IconButton(
                key: const Key('retirement-rules-link'),
                icon: const Icon(Icons.open_in_new),
                tooltip: vTexts.retirementOpenLink,
                onPressed: () => _open(pContext, _prepare),
              ),
            ],
          ),
          if (vQuarters != null && vOutlook != null)
            ListTile(
              key: const Key('retirement-quarters'),
              contentPadding: EdgeInsets.zero,
              leading: Icon(
                Icons.circle,
                key: Key('retirement-quarters-${vOutlook.light.name}'),
                color: switch (vOutlook.light) {
                  QuartersLight.good => Colors.green.shade400,
                  QuartersLight.watch => Colors.amber.shade600,
                  QuartersLight.bad => Theme.of(pContext).colorScheme.error,
                },
              ),
              title: Text(vTexts.retirementQuartersProgress(vQuarters, vRule.quarters)),
              subtitle: Text(vTexts.retirementQuartersProjected(vOutlook.projected)),
            ),
          if (vPlan != null && vOutlook != null && vOutlook.missing > 0)
            FigureRow(
              key: const Key('retirement-compare'),
              title: vTexts.retirementCompareTitle,
              figures: [
                Figure(
                  label:
                      '${vTexts.retirementCompareLegal} · '
                      '${vTexts.retirementCompareDecote(_percent(decoteBp(vOutlook.missing)))}',
                  value: money(vPlan.pensionCents),
                ),
                Figure(
                  label: vTexts.retirementCompareFull,
                  value: money(pensionAtFullRate(vPlan.pensionCents, vOutlook.missing)),
                ),
              ],
            ),
        ],
        const SizedBox(height: 8),
        step('account', Icons.how_to_reg_outlined, vTexts.retirementStepAccount, _infoRetraite),
        step('career', Icons.fact_check_outlined, vTexts.retirementStepCareer, _infoRetraite),
        step('simulate', Icons.calculate_outlined, vTexts.retirementStepSimulate, _infoRetraite),
        if (papers != null && vDeparture != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              key: const Key('retirement-add-due'),
              onPressed: () => _addDue(pContext, retirementRequestFrom(vDeparture)),
              icon: const Icon(Icons.event_available_outlined),
              label: Text(vTexts.retirementDueAdd),
            ),
          ),
        step(
          'ask',
          Icons.outgoing_mail,
          vDeparture == null
              ? vTexts.retirementStepAsk
              : vTexts.retirementStepAskFrom(vFormat.format(retirementRequestFrom(vDeparture))),
          _prepare,
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}

/// Un pourcentage en points de base, à la française : 125 donne « 1,25 ».
String _percent(int pBasisPoints) => (pBasisPoints / 100).toString().replaceAll('.', ',');
