import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import 'car_log_screen.dart';
import 'claims_screen.dart';
import 'home_cost_screen.dart';
import 'incidents_screen.dart';
import 'meters_screen.dart';
import 'rental_screen.dart';
import 'declaration_screen.dart';
import 'tax_hub_screen.dart';
import 'tax_receipts_screen.dart';
import 'trips_screen.dart';
import 'year_budget_screen.dart';
import '../storage/proof_store.dart';

/// Onglet Maison : tout ce qui touche aux lieux et aux biens (logements loués, voiture, coût de la
/// maison, compteurs, sinistres, santé).
class HouseScreen extends StatelessWidget {
  const HouseScreen({super.key, required this.items, this.settings, this.papers});

  final ItemsController items;
  final SettingsController? settings;
  final PapersController? papers;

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
    trailing: const Icon(Icons.chevron_right),
    onTap: () => Navigator.of(pContext).push(MaterialPageRoute<void>(builder: pBuilder)),
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vSettings = settings;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.navHouse)),
      body: ListView(
        children: [
          _tile(
            pContext,
            pKey: const Key('house-car'),
            pIcon: Icons.directions_car_outlined,
            pTitle: vTexts.carLogTitle,
            pBuilder: (_) => CarLogScreen(items: items, settings: vSettings),
          ),
          _tile(
            pContext,
            pKey: const Key('house-cost'),
            pIcon: Icons.house_outlined,
            pTitle: vTexts.homeCostTitle,
            pBuilder: (_) => HomeCostScreen(items: items, settings: vSettings),
          ),
          if (vSettings != null) ...[
            _tile(
              pContext,
              pKey: const Key('house-rental'),
              pIcon: Icons.real_estate_agent_outlined,
              pTitle: vTexts.rentalTitle,
              pBuilder: (_) => RentalScreen(settings: vSettings, now: items.now, items: items),
            ),
            _tile(
              pContext,
              pKey: const Key('house-meters'),
              pIcon: Icons.speed_outlined,
              pTitle: vTexts.metersOpen,
              pBuilder: (_) => MetersScreen(
                settings: vSettings,
                readPhoto: switch (items.proofs) {
                  final ProofStore vProofs => () => vProofs.readPhoto(ProofSource.camera),
                  null => null,
                },
              ),
            ),
            _tile(
              pContext,
              pKey: const Key('house-incidents'),
              pIcon: Icons.report_problem_outlined,
              pTitle: vTexts.incidentsOpen,
              pBuilder: (_) => IncidentsScreen(settings: vSettings, proofs: items.proofs),
            ),
            _tile(
              pContext,
              pKey: const Key('house-tax'),
              pIcon: Icons.account_balance_outlined,
              pTitle: vTexts.taxHubTitle,
              pBuilder: (_) => TaxHubScreen(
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
              pKey: const Key('house-declaration'),
              pIcon: Icons.fact_check_outlined,
              pTitle: vTexts.declTitle,
              pBuilder: (_) => DeclarationScreen(settings: vSettings, clock: () => items.now),
            ),
            _tile(
              pContext,
              pKey: const Key('house-budget'),
              pIcon: Icons.event_note_outlined,
              pTitle: vTexts.yearBudgetTitle,
              pBuilder: (_) => YearBudgetScreen(items: items, settings: vSettings),
            ),
            _tile(
              pContext,
              pKey: const Key('house-receipts'),
              pIcon: Icons.receipt_long_outlined,
              pTitle: vTexts.receiptsTitle,
              pBuilder: (_) => TaxReceiptsScreen(
                settings: vSettings,
                clock: () => items.now,
                items: items,
                readPhoto: switch (items.proofs) {
                  final ProofStore vProofs => () => vProofs.readPhoto(ProofSource.camera),
                  null => null,
                },
              ),
            ),
            _tile(
              pContext,
              pKey: const Key('house-claims'),
              pIcon: Icons.health_and_safety_outlined,
              pTitle: vTexts.claimsOpen,
              pBuilder: (_) => ClaimsScreen(settings: vSettings),
            ),
            _tile(
              pContext,
              pKey: const Key('house-trips'),
              pIcon: Icons.luggage_outlined,
              pTitle: vTexts.tripsTitle,
              pBuilder: (_) => TripsScreen(
                settings: vSettings,
                papers: papers,
                items: items,
                now: () => items.now,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
