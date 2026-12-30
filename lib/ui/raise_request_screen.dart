import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/raise_request.dart';
import '../storage/file_sharer.dart';

/// « Demander une augmentation » : un message prêt à envoyer, bâti avec les seuls faits que les
/// bulletins établissent. À relire et à adapter avant de l'envoyer.
class RaiseRequestScreen extends StatelessWidget {
  const RaiseRequestScreen({
    super.key,
    required this.facts,
    this.sharer = const SystemFileSharer(),
  });

  final RaiseFacts facts;
  final FileSharer sharer;

  String _percent(int pPermille) =>
      '${(pPermille / 10).toStringAsFixed(1).replaceAll('.', ',')} %';

  /// Le texte du message, une phrase par fait établi.
  String message(AppLocalizations pTexts) {
    final vYears = facts.seniorityYears;
    final vAgo = facts.monthsSinceRaise;
    final vGrid = facts.gridRisePermille;
    final vSalary = facts.salaryRisePermille;

    return [
      pTexts.raiseGreeting,
      '',
      pTexts.raiseIntro,
      if (vYears != null) pTexts.raiseSeniority(vYears),
      if (vAgo != null) pTexts.raiseLastRaise(vAgo),
      if (vGrid != null && vSalary != null) pTexts.raiseGrid(_percent(vGrid), _percent(vSalary)),
      '',
      pTexts.raiseClosing,
    ].join('\n');
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vText = message(vTexts);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.raiseTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: SelectableText(vText, key: const Key('raise-text')),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              FilledButton.icon(
                key: const Key('raise-copy'),
                icon: const Icon(Icons.copy),
                label: Text(vTexts.raiseCopy),
                onPressed: () async {
                  final vMessenger = ScaffoldMessenger.of(pContext);
                  final vDone = vTexts.raiseCopied;
                  await Clipboard.setData(ClipboardData(text: vText));
                  vMessenger.showSnackBar(SnackBar(content: Text(vDone)));
                },
              ),
              OutlinedButton.icon(
                key: const Key('raise-share'),
                icon: const Icon(Icons.ios_share),
                label: Text(vTexts.raiseShare),
                onPressed: () => sharer.shareText('demande.txt', vText, pMime: 'text/plain'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
