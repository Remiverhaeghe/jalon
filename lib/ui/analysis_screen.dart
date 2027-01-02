import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/year_budget.dart';
import '../logic/year_wheel.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../storage/file_sharer.dart';
import '../storage/pc_bridge_store.dart';
import '../state/settings_controller.dart';
import '../storage/proof_store.dart';
import 'holdings_screen.dart';
import 'job_screen.dart';
import 'loans_screen.dart';
import 'money_overview_screen.dart';
import 'profile_picker.dart';
import 'retirement_screen.dart';
import 'reviews_screen.dart';
import 'statements_screen.dart';
import 'tax_hub_screen.dart';
import 'year_wheel_card.dart';
import 'year_wheel_share.dart';
import 'year_budget_screen.dart';

/// Onglet Argent : vue d'ensemble, relevés, patrimoine, crédits, retraite, impôts, bilans et budget.
class AnalysisScreen extends StatelessWidget {
  const AnalysisScreen({
    super.key,
    required this.items,
    this.settings,
    this.papers,
    this.pcBridge,
    this.sharer = const SystemFileSharer(),
  });

  final ItemsController items;
  final SettingsController? settings;
  final PapersController? papers;

  /// Réglage du pont PC, pour récupérer des relevés posés sur l'ordinateur.
  final PcBridgeStore? pcBridge;

  /// Envoi du PDF de la roue ; remplacé par un faux dans les tests.
  final FileSharer sharer;

  Widget _tile(
    BuildContext pContext, {
    required Key pKey,
    required IconData pIcon,
    required String pTitle,
    required WidgetBuilder pBuilder,
  }) => ListTile(
    key: pKey,
    leading: Icon(pIcon),
    title: Text(pTitle),
    onTap: () => Navigator.of(pContext).push(MaterialPageRoute<void>(builder: pBuilder)),
  );

  Widget _budgetScreen(SettingsController pSettings) => YearBudgetScreen(
    items: items,
    settings: pSettings,
    readPhoto: switch (items.proofs) {
      final ProofStore vProofs => () => vProofs.readPhoto(ProofSource.camera),
      null => null,
    },
  );

  /// La roue de l'année : rien quand aucune grosse dépense n'est prévue.
  Widget _yearWheel(BuildContext pContext, SettingsController pSettings) => ListenableBuilder(
    listenable: Listenable.merge([items, pSettings]),
    builder: (pContext, _) {
      final vNow = items.now;
      final vExpenses = bigExpensesOfYear(
        items.items,
        vNow.year,
        pRental: pSettings.rental,
        pInstallmentCents: pSettings.taxInstallmentCents,
      );
      final vWheel = yearWheelOf(vExpenses, vNow.year, vNow);
      if (vWheel.isEmpty) {
        return const SizedBox.shrink();
      }

      return YearWheelCard(
        wheel: vWheel,
        onShare: () => shareYearWheel(
          pContext,
          pExpenses: vExpenses,
          pYear: vNow.year,
          pNow: vNow,
          pSharer: sharer,
        ),
        onTap: () => Navigator.of(
          pContext,
        ).push(MaterialPageRoute<void>(builder: (_) => _budgetScreen(pSettings))),
      );
    },
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vSettings = settings;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.navMoney)),
      body: ListView(
        children: [
          if (vSettings != null) ProfilePicker(settings: vSettings, items: items, papers: papers),
          if (vSettings != null)
            _tile(
              pContext,
              pKey: const Key('money-job'),
              pIcon: Icons.work_outline,
              pTitle: vTexts.jobOverviewTitle,
              pBuilder: (_) => JobScreen(
                settings: vSettings,
                now: items.now,
                papers: papers,
                pcBridge: pcBridge,
              ),
            ),
          if (vSettings != null)
            _tile(
              pContext,
              pKey: const Key('money-overview'),
              pIcon: Icons.account_balance_wallet_outlined,
              pTitle: vTexts.moneyOverviewTitle,
              pBuilder: (_) =>
                  MoneyOverviewScreen(settings: vSettings, now: items.now, papers: papers),
            ),
          if (vSettings != null) _yearWheel(pContext, vSettings),
          _tile(
            pContext,
            pKey: const Key('analysis-reviews'),
            pIcon: Icons.insights_outlined,
            pTitle: vTexts.reviewsOpen,
            pBuilder: (_) => ReviewsScreen(items: items, settings: vSettings, papers: papers),
          ),
          _tile(
            pContext,
            pKey: const Key('analysis-statements'),
            pIcon: Icons.account_balance_outlined,
            pTitle: vTexts.statementsTitle,
            pBuilder: (_) => StatementsScreen(
              items: items,
              settings: vSettings,
              papers: papers,
              collapseDetail: true,
              pcBridge: pcBridge,
            ),
          ),
          if (vSettings != null)
            _tile(
              pContext,
              pKey: const Key('analysis-budget'),
              pIcon: Icons.pie_chart_outline,
              pTitle: vTexts.yearBudgetTitle,
              pBuilder: (_) => _budgetScreen(vSettings),
            ),
          if (vSettings != null) ...[
            _tile(
              pContext,
              pKey: const Key('money-holdings'),
              pIcon: Icons.savings_outlined,
              pTitle: vTexts.holdingsTitle,
              pBuilder: (_) => HoldingsScreen(settings: vSettings, now: items.now, papers: papers),
            ),
            _tile(
              pContext,
              pKey: const Key('money-loans'),
              pIcon: Icons.request_quote_outlined,
              pTitle: vTexts.loansTitle,
              pBuilder: (_) => LoansScreen(
                settings: vSettings,
                now: items.now,
                papers: papers,
                pcBridge: pcBridge,
              ),
            ),
            _tile(
              pContext,
              pKey: const Key('money-retirement'),
              pIcon: Icons.elderly_outlined,
              pTitle: vTexts.retirementTitle,
              pBuilder: (_) => RetirementScreen(settings: vSettings, papers: papers),
            ),
            _tile(
              pContext,
              pKey: const Key('money-tax'),
              pIcon: Icons.account_balance_outlined,
              pTitle: vTexts.taxHubTitle,
              pBuilder: (_) => TaxHubScreen(
                items: items,
                settings: vSettings,
                papers: papers,
                readPhoto: switch (items.proofs) {
                  final ProofStore vProofs => () => vProofs.readPhoto(ProofSource.camera),
                  null => null,
                },
              ),
            ),
          ],
        ],
      ),
    );
  }
}
