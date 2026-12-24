import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../storage/pc_bridge_store.dart';
import '../state/settings_controller.dart';
import '../storage/proof_store.dart';
import 'reviews_screen.dart';
import 'statements_screen.dart';
import 'warranty_year_screen.dart';
import 'year_budget_screen.dart';

/// Onglet Analyses : bilans, relevés de compte (lus dans les dossiers de papiers) et budget.
class AnalysisScreen extends StatelessWidget {
  const AnalysisScreen({
    super.key,
    required this.items,
    this.settings,
    this.papers,
    this.pcBridge,
  });

  final ItemsController items;
  final SettingsController? settings;
  final PapersController? papers;

  /// Réglage du pont PC, pour récupérer des relevés posés sur l'ordinateur.
  final PcBridgeStore? pcBridge;

  Widget _tile(
    BuildContext pContext, {
    required Key pKey,
    required IconData pIcon,
    required String pTitle,
    required String pHint,
    required WidgetBuilder pBuilder,
  }) => ListTile(
    key: pKey,
    leading: Icon(pIcon),
    title: Text(pTitle),
    subtitle: Text(pHint),
    trailing: const Icon(Icons.chevron_right),
    onTap: () => Navigator.of(pContext).push(MaterialPageRoute<void>(builder: pBuilder)),
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vSettings = settings;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.navAnalysis)),
      body: ListView(
        children: [
          _tile(
            pContext,
            pKey: const Key('analysis-reviews'),
            pIcon: Icons.insights_outlined,
            pTitle: vTexts.reviewsOpen,
            pHint: vTexts.analysisReviewsHint,
            pBuilder: (_) => ReviewsScreen(items: items, settings: vSettings, papers: papers),
          ),
          _tile(
            pContext,
            pKey: const Key('analysis-statements'),
            pIcon: Icons.account_balance_outlined,
            pTitle: vTexts.statementsTitle,
            pHint: vTexts.analysisStatementsHint,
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
              pHint: vTexts.analysisBudgetHint,
              pBuilder: (_) => YearBudgetScreen(
                items: items,
                settings: vSettings,
                readPhoto: switch (items.proofs) {
                  final ProofStore vProofs => () => vProofs.readPhoto(ProofSource.camera),
                  null => null,
                },
              ),
            ),
          _tile(
            pContext,
            pKey: const Key('analysis-warranties'),
            pIcon: Icons.shield_outlined,
            pTitle: vTexts.warrantyYearTitle,
            pHint: vTexts.analysisWarrantiesHint,
            pBuilder: (_) => WarrantyYearScreen(items: items),
          ),
        ],
      ),
    );
  }
}
