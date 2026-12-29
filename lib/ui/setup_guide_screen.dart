import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/setup_guide.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/setup_guide_store.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'holdings_screen.dart';
import 'loans_screen.dart';
import 'car_screen.dart';
import 'papers_screen.dart';
import 'rental_screen.dart';
import 'section_title.dart';

/// « Bien démarrer » : ce qu'il faut à une personne pour que l'appli fasse son bilan. Chaque étape
/// s'ajoute d'un geste, ou se laisse de côté ; rien ne bloque.
class SetupGuideScreen extends StatefulWidget {
  const SetupGuideScreen({
    super.key,
    required this.settings,
    required this.papers,
    required this.items,
    this.sharer = const SystemFileSharer(),
  });

  final SettingsController settings;
  final PapersController papers;
  final ItemsController items;
  final FileSharer sharer;

  @override
  State<SetupGuideScreen> createState() => _SetupGuideScreenState();
}

class _SetupGuideScreenState extends State<SetupGuideScreen> {
  String? _folderId;
  var _goal = GuideGoal.all;

  static IconData _icon(GuideStep pStep) => switch (pStep) {
    GuideStep.statements => Icons.account_balance_outlined,
    GuideStep.payslip => Icons.payments_outlined,
    GuideStep.taxNotice => Icons.description_outlined,
    GuideStep.loans => Icons.home_work_outlined,
    GuideStep.holdings => Icons.trending_up,
    GuideStep.pension => Icons.elderly_outlined,
    GuideStep.homeInsurance => Icons.shield_outlined,
    GuideStep.identity => Icons.badge_outlined,
    GuideStep.rentalUnit => Icons.key_outlined,
    GuideStep.rentReceipt => Icons.receipt_outlined,
    GuideStep.car => Icons.directions_car_outlined,
  };

  static IconData _goalIcon(GuideGoal pGoal) => switch (pGoal) {
    GuideGoal.all => Icons.checklist,
    GuideGoal.overview => Icons.account_balance_wallet_outlined,
    GuideGoal.tax => Icons.description_outlined,
    GuideGoal.rental => Icons.key_outlined,
    GuideGoal.car => Icons.directions_car_outlined,
    GuideGoal.retirement => Icons.elderly_outlined,
  };

  static String _goalName(AppLocalizations pTexts, GuideGoal pGoal) => switch (pGoal) {
    GuideGoal.all => pTexts.guideGoalAll,
    GuideGoal.overview => pTexts.guideGoalOverview,
    GuideGoal.tax => pTexts.guideGoalTax,
    GuideGoal.rental => pTexts.guideGoalRental,
    GuideGoal.car => pTexts.guideGoalCar,
    GuideGoal.retirement => pTexts.guideGoalRetirement,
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
    GuideStep.rentalUnit => pTexts.guideRentalUnit,
    GuideStep.rentReceipt => pTexts.guideRentReceipt,
    GuideStep.car => pTexts.guideCar,
  };

  /// Ce que l'appli sait de la personne choisie.
  ({String folderId, GuideFacts facts, Set<GuideStep> skipped, String name}) _state() =>
      guideSnapshot(widget.settings, widget.papers, widget.items.now, _folderId);

  /// Ouvre l'écran de [pStep] ; une fois l'étape faite au retour, ouvre la suivante à faire.
  Future<void> _open(GuideStep pStep) async {
    final vNow = widget.items.now;
    final vPage = switch (guideTarget(pStep)) {
      GuideTarget.papers => PapersScreen(
        papers: widget.papers,
        settings: widget.settings,
        items: widget.items,
      ),
      GuideTarget.loans => LoansScreen(settings: widget.settings, now: vNow),
      GuideTarget.holdings => HoldingsScreen(settings: widget.settings, now: vNow),
      GuideTarget.rental => RentalScreen(settings: widget.settings, now: vNow, items: widget.items),
      GuideTarget.car => CarScreen(settings: widget.settings, items: widget.items),
    };
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => vPage));
    if (!mounted) {
      return;
    }
    final vNow2 = _state();
    if (guideState(pStep, vNow2.facts, vNow2.skipped) != GuideState.done) {
      return;
    }
    if (guideNext(pStep, vNow2.facts, vNow2.skipped, _goal) case final GuideStep vNext) {
      await _open(vNext);
    }
  }

  /// La demande à envoyer à la personne : ce qu'il manque encore, une ligne par papier.
  Future<void> _ask(AppLocalizations pTexts) {
    final vState = _state();
    final vLines = [
      for (final vStep in guideMissing(vState.facts, vState.skipped, _goal))
        '- ${_title(pTexts, vStep)}',
    ];

    return widget.sharer.shareText(
      'demande-de-papiers.txt',
      '${pTexts.guideAskIntro}\n${vLines.join('\n')}\n',
      pMime: 'text/plain',
    );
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
          final vState = _state();
          final vFolderId = vState.folderId;
          final vFacts = vState.facts;
          final vSkipped = vState.skipped;
          final vProgress = guideProgress(vFacts, vSkipped, _goal);
          final vMissing = guideMissing(vFacts, vSkipped, _goal);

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
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final vGoal in GuideGoal.values)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            key: Key('guide-goal-${vGoal.name}'),
                            avatar: Icon(_goalIcon(vGoal), size: 18),
                            label: Text(_goalName(vTexts, vGoal)),
                            selected: vGoal == _goal,
                            onSelected: (_) => setState(() => _goal = vGoal),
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
              if (_goal == GuideGoal.all) ...[
                for (final vGroup in GuideGroup.values) ...[
                  sectionTitle(
                    pContext,
                    vGroup == GuideGroup.money
                        ? Icons.account_balance_wallet_outlined
                        : Icons.home_outlined,
                    vGroup == GuideGroup.money ? vTexts.guideMoney : vTexts.guideHome,
                  ),
                  const SizedBox(height: 4),
                  for (final vStep in GuideStep.values.where((pOne) => pOne.group == vGroup))
                    step(vStep),
                  const SizedBox(height: 8),
                ],
              ] else
                for (final vStep in guideSteps(_goal)) step(vStep),
              if (vMissing.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: FilledButton.icon(
                    key: const Key('guide-ask'),
                    onPressed: () => _ask(vTexts),
                    icon: const Icon(Icons.send_outlined),
                    label: Text(vTexts.guideAsk),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
