import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/convention_rights.dart';
import 'rights_text.dart';
import 'section_title.dart';

/// Ouvre un texte officiel dans le navigateur du téléphone, à la demande : l'appli ne fait aucune
/// requête et n'envoie rien, elle passe l'adresse au navigateur.
Future<bool> launchSource(Uri pUri) async {
  if (!isSourceUri(pUri)) {
    return false;
  }
  try {
    return await launchUrl(pUri, mode: LaunchMode.externalApplication);
  } on Object {
    return false;
  }
}

/// Les droits du poste Syntec, par sujet : ce que dit la convention, ce que dit la loi, ce qui est
/// mieux, et deux boutons pour aller lire la source.
class RightsScreen extends StatelessWidget {
  const RightsScreen({super.key, required this.profile, this.launcher = launchSource});

  final RightsProfile profile;
  final Future<bool> Function(Uri pUri) launcher;

  Future<void> _open(BuildContext pContext, Uri pUri) async {
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vFailed = AppLocalizations.of(pContext).rightSourceFailed;
    if (!await launcher(pUri)) {
      vMessenger.showSnackBar(SnackBar(content: Text(vFailed)));
    }
  }

  Widget _line(BuildContext pContext, String pLabel, String? pText, Color pColor) => pText == null
      ? const SizedBox.shrink()
      : Padding(
          padding: const EdgeInsets.only(top: 2),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: '$pLabel  ',
                  style: TextStyle(color: pColor, fontWeight: FontWeight.w600),
                ),
                TextSpan(text: pText),
              ],
            ),
          ),
        );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vScheme = Theme.of(pContext).colorScheme;
    final vRights = syntecRights(profile);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.rightsTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final vGroup in RightGroup.values)
              if (vRights.any((pRight) => pRight.group == vGroup)) ...[
                sectionTitle(pContext, rightGroupIcon(vGroup), rightGroupName(vTexts, vGroup)),
                for (final vRight in vRights.where((pRight) => pRight.group == vGroup))
                  Card(
                    key: Key('right-${vRight.key.name}'),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  rightTitle(vTexts, vRight.key),
                                  style: Theme.of(pContext).textTheme.titleSmall,
                                ),
                                _line(
                                  pContext,
                                  vTexts.rightConvention,
                                  rightValueText(vTexts, vRight, pLaw: false),
                                  vScheme.primary,
                                ),
                                _line(
                                  pContext,
                                  vTexts.rightLaw,
                                  rightValueText(vTexts, vRight, pLaw: true),
                                  vScheme.secondary,
                                ),
                                const SizedBox(height: 6),
                                Chip(
                                  key: Key('right-verdict-${vRight.key.name}'),
                                  visualDensity: VisualDensity.compact,
                                  avatar: Icon(rightVerdictIcon(vRight.verdict), size: 18),
                                  label: Text(rightVerdictText(vTexts, vRight.verdict)),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            children: [
                              IconButton(
                                key: Key('right-src-conv-${vRight.key.name}'),
                                icon: const Icon(Icons.menu_book_outlined),
                                tooltip: vTexts.rightOpenConvention,
                                onPressed: () => _open(pContext, vRight.conventionUrl),
                              ),
                              if (vRight.lawUrl != null)
                                IconButton(
                                  key: Key('right-src-law-${vRight.key.name}'),
                                  icon: const Icon(Icons.gavel_outlined),
                                  tooltip: vTexts.rightOpenLaw,
                                  onPressed: () => _open(pContext, vRight.lawUrl!),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
              ],
            Text(vTexts.rightsNote, style: Theme.of(pContext).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
