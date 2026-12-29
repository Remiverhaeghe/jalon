import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';
import '../logic/setup_guide.dart';
import '../state/holdings_store.dart';
import '../state/items_controller.dart';
import '../state/loans_store.dart';
import '../state/papers_controller.dart';
import '../state/setup_guide_store.dart';
import '../state/settings_controller.dart';
import 'holdings_screen.dart';
import 'loans_screen.dart';
import 'papers_screen.dart';
import 'section_title.dart';

/// « Bien démarrer » : ce qu'il faut à une personne pour que l'appli fasse son bilan. Chaque étape
/// s'ajoute d'un geste, ou se laisse de côté ; rien ne bloque.
class SetupGuideScreen extends StatefulWidget {
  const SetupGuideScreen({
    super.key,
    required this.settings,
    required this.papers,
    required this.items,
  });

  final SettingsController settings;
  final PapersController papers;
  final ItemsController items;

  @override
  State<SetupGuideScreen> createState() => _SetupGuideScreenState();
}

class _SetupGuideScreenState extends State<SetupGuideScreen> {
  String? _folderId;

  static IconData _icon(GuideStep pStep) => switch (pStep) {
    GuideStep.statements => Icons.account_balance_outlined,
    GuideStep.payslip => Icons.payments_outlined,
    GuideStep.taxNotice => Icons.description_outlined,
    GuideStep.loans => Icons.home_work_outlined,
    GuideStep.holdings => Icons.trending_up,
    GuideStep.pension => Icons.elderly_outlined,
    GuideStep.homeInsurance => Icons.shield_outlined,
    GuideStep.identity => Icons.badge_outlined,
  };

  static String _title(AppLocalizations pTexts, GuideStep pStep) => switch (pStep) {
    GuideStep.statements => pTexts.guideStatements,
    GuideStep.payslip => pTexts.guidePayslip,
    GuideStep.taxNotice => pTexts.guideTaxNotice,
    GuideStep.loans => pTexts.guideLoans,
    GuideStep.holdings => pTexts.guideHoldings,
    GuideStep.pension => pTexts.guidePension,
    GuideStep.homeInsurance => pTexts.guideHomeInsurance,
    GuideStep.identity => pTexts.guideIdentity,
  };

  void _open(GuideStep pStep) {
    final vNow = widget.items.now;
    final vPage = switch (guideTarget(pStep)) {
      GuideTarget.papers => PapersScreen(
        papers: widget.papers,
        settings: widget.settings,
        items: widget.items,
      ),
      GuideTarget.loans => LoansScreen(settings: widget.settings, now: vNow),
      GuideTarget.holdings => HoldingsScreen(settings: widget.settings, now: vNow),
    };
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => vPage));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vScheme = Theme.of(pContext).colorScheme;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.guideTitle)),
      body: ListenableBuilder(
        listenable: Listenable.merge([widget.settings, widget.papers]),
        builder: (pBuilder, _) {
          final vFolders = widget.papers.folders;
          final vFolder =
              vFolders.where((pOne) => pOne.id == _folderId).firstOrNull ?? vFolders.firstOrNull;
          final vFolderId = vFolder?.id ?? '';
          final vOwner = vFolder?.ownerId ?? '';
          final vPaperFacts = guidePaperFacts(
            widget.papers.data.papers,
            vFolderId,
            widget.items.now,
          );
          final vFacts = GuideFacts(
            paperKinds: vPaperFacts.kinds,
            statementMonths: vPaperFacts.statementMonths,
            loans: widget.settings.loans.where((pOne) => pOne.ownerId == vOwner).length,
            holdings: widget.settings.holdings.where((pOne) => pOne.ownerId == vOwner).length,
          );
          final vSkipped = widget.settings.guideSkipped(vFolderId);
          final vProgress = guideProgress(vFacts, vSkipped);

          Widget step(GuideStep pStep) {
            final vState = guideState(pStep, vFacts, vSkipped);
            final vColor = switch (vState) {
              GuideState.done => Colors.green.shade400,
              GuideState.partial => Colors.amber.shade600,
              GuideState.todo => vScheme.primary,
              GuideState.skipped => vScheme.outline,
            };

            return Card(
              key: Key('guide-${pStep.name}'),
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: vColor.withValues(alpha: 0.18),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    vState == GuideState.done ? Icons.check : _icon(pStep),
                    key: Key('guide-state-${pStep.name}-${vState.name}'),
                    color: vColor,
                  ),
                ),
                title: Text(
                  _title(vTexts, pStep),
                  style: vState == GuideState.skipped
                      ? TextStyle(color: vScheme.outline, decoration: TextDecoration.lineThrough)
                      : null,
                ),
                trailing: switch (vState) {
                  GuideState.done => null,
                  GuideState.skipped => IconButton(
                    key: Key('guide-back-${pStep.name}'),
                    tooltip: vTexts.guideBack,
                    icon: const Icon(Icons.undo),
                    onPressed: () =>
                        widget.settings.setGuideSkipped(vFolderId, pStep, pSkipped: false),
                  ),
                  GuideState.partial || GuideState.todo => Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        key: Key('guide-skip-${pStep.name}'),
                        tooltip: vTexts.guideSkip,
                        icon: const Icon(Icons.block),
                        onPressed: () =>
                            widget.settings.setGuideSkipped(vFolderId, pStep, pSkipped: true),
                      ),
                      IconButton(
                        key: Key('guide-add-${pStep.name}'),
                        tooltip: vTexts.guideAdd,
                        icon: Icon(Icons.add_circle, color: vScheme.primary),
                        onPressed: () => _open(pStep),
                      ),
                    ],
                  ),
                },
                onTap: vState == GuideState.todo || vState == GuideState.partial
                    ? () => _open(pStep)
                    : null,
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                key: const Key('guide-progress'),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 64,
                        height: 64,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            CircularProgressIndicator(
                              value: vProgress.settled / vProgress.total,
                              strokeWidth: 8,
                              strokeCap: StrokeCap.round,
                              backgroundColor: vScheme.surfaceContainerHighest,
                            ),
                            Text(
                              '${vProgress.settled}/${vProgress.total}',
                              style: Theme.of(pContext).textTheme.titleMedium,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          vTexts.guideNothingBlocks,
                          style: Theme.of(pContext).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (vFolders.length > 1)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      for (final vOne in vFolders)
                        ChoiceChip(
                          key: Key('guide-person-${vOne.id}'),
                          avatar: const Icon(Icons.person_outline, size: 18),
                          label: Text(vOne.name),
                          selected: vOne.id == vFolderId,
                          onSelected: (_) => setState(() => _folderId = vOne.id),
                        ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              sectionTitle(pContext, Icons.account_balance_wallet_outlined, vTexts.guideMoney),
              const SizedBox(height: 4),
              for (final vStep in GuideStep.values.where((pOne) => pOne.group == GuideGroup.money))
                step(vStep),
              const SizedBox(height: 8),
              sectionTitle(pContext, Icons.home_outlined, vTexts.guideHome),
              const SizedBox(height: 4),
              for (final vStep in GuideStep.values.where((pOne) => pOne.group == GuideGroup.home))
                step(vStep),
            ],
          );
        },
      ),
    );
  }
}
