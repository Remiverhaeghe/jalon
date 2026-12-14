import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';
import 'car_log_screen.dart';
import 'costs_screen.dart';
import 'home_cost_screen.dart';
import 'incomplete_screen.dart';
import 'inventory_screen.dart';
import 'renegotiate_screen.dart';

/// Les bilans tirés des éléments : carnet d'entretien, ce que coûte la maison, contrats à regarder.
class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({super.key, required this.items, this.settings});

  final ItemsController items;
  final SettingsController? settings;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vNavigator = Navigator.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.reviewsTitle)),
      body: ListView(
        children: [
          ListTile(
            key: const Key('review-car'),
            leading: const Icon(Icons.directions_car_outlined),
            title: Text(vTexts.carLogTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => vNavigator.push(
              MaterialPageRoute<void>(builder: (_) => CarLogScreen(items: items)),
            ),
          ),
          ListTile(
            key: const Key('review-home'),
            leading: const Icon(Icons.house_outlined),
            title: Text(vTexts.homeCostTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => vNavigator.push(
              MaterialPageRoute<void>(
                builder: (_) => HomeCostScreen(items: items, settings: settings),
              ),
            ),
          ),
          ListTile(
            key: const Key('review-renegotiate'),
            leading: const Icon(Icons.price_change_outlined),
            title: Text(vTexts.renegotiateTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => vNavigator.push(
              MaterialPageRoute<void>(builder: (_) => RenegotiateScreen(items: items)),
            ),
          ),
          ListTile(
            key: const Key('review-costs'),
            leading: const Icon(Icons.payments_outlined),
            title: Text(vTexts.costsTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => vNavigator.push(
              MaterialPageRoute<void>(builder: (_) => CostsScreen(items: items)),
            ),
          ),
          ListTile(
            key: const Key('review-inventory'),
            leading: const Icon(Icons.kitchen_outlined),
            title: Text(vTexts.inventoryTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => vNavigator.push(
              MaterialPageRoute<void>(
                builder: (_) => InventoryScreen(items: items, settings: settings),
              ),
            ),
          ),
          ListTile(
            key: const Key('review-incomplete'),
            leading: const Icon(Icons.rule_outlined),
            title: Text(vTexts.incompleteTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => vNavigator.push(
              MaterialPageRoute<void>(builder: (_) => IncompleteScreen(items: items)),
            ),
          ),
        ],
      ),
    );
  }
}
