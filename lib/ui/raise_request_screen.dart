import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/raise_request.dart';
import '../storage/file_sharer.dart';

/// Les arguments que les bulletins établissent, que l'on peut garder ou retirer du message.
enum RaiseArgument { seniority, lastRaise, grid }

/// « Demander une augmentation » : les arguments que les bulletins établissent, chacun à garder ou
/// à retirer d'un geste, une demande chiffrée au choix, et le message qui se met à jour. À relire
/// et à adapter avant de l'envoyer.
class RaiseRequestScreen extends StatefulWidget {
  const RaiseRequestScreen({
    super.key,
    required this.facts,
    this.sharer = const SystemFileSharer(),
  });

  final RaiseFacts facts;
  final FileSharer sharer;

  @override
  State<RaiseRequestScreen> createState() => _RaiseRequestScreenState();
}

/// Les hausses proposées pour la demande, en pour cent ; 0 pour ne rien chiffrer.
const _askChoices = [0, 3, 5, 8];

class _RaiseRequestScreenState extends State<RaiseRequestScreen> {
  late final Set<RaiseArgument> _kept = {...available};
  int _ask = 0;

  /// Les arguments que les bulletins permettent d'établir.
  Set<RaiseArgument> get available => {
    if (widget.facts.seniorityYears != null) RaiseArgument.seniority,
    if (widget.facts.monthsSinceRaise != null) RaiseArgument.lastRaise,
    if (widget.facts.gridRisePermille != null && widget.facts.salaryRisePermille != null)
      RaiseArgument.grid,
  };

  String _percent(int pPermille) => '${(pPermille / 10).toStringAsFixed(1).replaceAll('.', ',')} %';

  /// Le texte du message : une phrase par argument gardé, puis la demande chiffrée s'il y en a une.
  String message(AppLocalizations pTexts) {
    final vFacts = widget.facts;

    return [
      pTexts.raiseGreeting,
      '',
      pTexts.raiseIntro,
      if (_kept.contains(RaiseArgument.seniority)) pTexts.raiseSeniority(vFacts.seniorityYears!),
      if (_kept.contains(RaiseArgument.lastRaise)) pTexts.raiseLastRaise(vFacts.monthsSinceRaise!),
      if (_kept.contains(RaiseArgument.grid))
        pTexts.raiseGrid(_percent(vFacts.gridRisePermille!), _percent(vFacts.salaryRisePermille!)),
      if (_ask > 0) pTexts.raiseAskSentence(_ask),
      '',
      pTexts.raiseClosing,
    ].join('\n');
  }

  void _toggle(RaiseArgument pArgument) => setState(() {
    if (!_kept.remove(pArgument)) {
      _kept.add(pArgument);
    }
  });

  Widget _argument(
    BuildContext pContext, {
    required RaiseArgument pArgument,
    required IconData pIcon,
    required String pValue,
    required String pCaption,
  }) {
    final vScheme = Theme.of(pContext).colorScheme;
    final vOn = _kept.contains(pArgument);

    return Card(
      key: Key('raise-arg-${pArgument.name}'),
      margin: EdgeInsets.zero,
      color: vOn ? vScheme.primaryContainer.withValues(alpha: 0.5) : null,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _toggle(pArgument),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: vScheme.primary.withValues(alpha: 0.18),
                child: Icon(pIcon, color: vScheme.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      pValue,
                      style: Theme.of(
                        pContext,
                      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    Text(pCaption, style: Theme.of(pContext).textTheme.bodySmall),
                  ],
                ),
              ),
              Icon(
                vOn ? Icons.check_circle : Icons.radio_button_unchecked,
                key: Key('raise-arg-${pArgument.name}-${vOn ? 'on' : 'off'}'),
                color: vOn ? vScheme.primary : null,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vFacts = widget.facts;
    final vText = message(vTexts);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.raiseTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (available.isNotEmpty) ...[
            Text(vTexts.raiseArguments, style: Theme.of(pContext).textTheme.titleMedium),
            const SizedBox(height: 8),
            Column(
              spacing: 8,
              children: [
                if (available.contains(RaiseArgument.seniority))
                  _argument(
                    pContext,
                    pArgument: RaiseArgument.seniority,
                    pIcon: Icons.workspace_premium_outlined,
                    pValue: vTexts.raiseValueYears(vFacts.seniorityYears!),
                    pCaption: vTexts.raiseCapSeniority,
                  ),
                if (available.contains(RaiseArgument.lastRaise))
                  _argument(
                    pContext,
                    pArgument: RaiseArgument.lastRaise,
                    pIcon: Icons.hourglass_bottom,
                    pValue: vTexts.raiseValueMonths(vFacts.monthsSinceRaise!),
                    pCaption: vTexts.raiseCapLastRaise,
                  ),
                if (available.contains(RaiseArgument.grid))
                  _argument(
                    pContext,
                    pArgument: RaiseArgument.grid,
                    pIcon: Icons.trending_up,
                    pValue: vTexts.raiseValueGrid(
                      _percent(vFacts.gridRisePermille!),
                      _percent(vFacts.salaryRisePermille!),
                    ),
                    pCaption: vTexts.raiseCapGrid,
                  ),
              ],
            ),
            const SizedBox(height: 16),
          ],
          Text(vTexts.raiseAsk, style: Theme.of(pContext).textTheme.titleMedium),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final vChoice in _askChoices)
                ChoiceChip(
                  key: Key('raise-ask-$vChoice'),
                  label: Text(vChoice == 0 ? vTexts.raiseAskNone : vTexts.raiseAskPercent(vChoice)),
                  selected: _ask == vChoice,
                  onSelected: (_) => setState(() => _ask = vChoice),
                ),
            ],
          ),
          const SizedBox(height: 16),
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
                onPressed: () => widget.sharer.shareText('demande.txt', vText, pMime: 'text/plain'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
