import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';
import '../logic/profiles.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import 'car_log_screen.dart';
import 'claims_screen.dart';
import 'home_cost_screen.dart';
import 'incidents_screen.dart';
import 'meters_screen.dart';
import 'rental_screen.dart';
import 'move_screen.dart';
import 'paper_shelf.dart';
import 'profile_picker.dart';
import 'trips_screen.dart';
import 'warranty_year_screen.dart';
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
          if (vSettings != null) ProfilePicker(settings: vSettings, items: items, papers: papers),
          if (papers != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: PaperShelf(
                papers: papers!,
                view: vSettings?.profileView ?? const ProfileView.all(),
                kinds: const {
                  PaperKind.rentReceipt,
                  PaperKind.energyBill,
                  PaperKind.phoneBill,
                  PaperKind.insuranceCertificate,
                },
              ),
            ),
          _tile(
            pContext,
            pKey: const Key('house-car'),
            pIcon: Icons.directions_car_outlined,
            pTitle: vTexts.carLogTitle,
            pBuilder: (_) => CarLogScreen(items: items, settings: vSettings, papers: papers),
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
            _tile(
              pContext,
              pKey: const Key('house-move'),
              pIcon: Icons.local_shipping_outlined,
              pTitle: vTexts.moveTitle,
              pBuilder: (_) => MoveScreen(settings: vSettings),
            ),
          ],
          _tile(
            pContext,
            pKey: const Key('house-warranties'),
            pIcon: Icons.shield_outlined,
            pTitle: vTexts.warrantyYearTitle,
            pBuilder: (_) => WarrantyYearScreen(items: items),
          ),
        ],
      ),
    );
  }
}
