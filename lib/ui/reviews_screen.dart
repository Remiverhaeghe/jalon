import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/key_figures.dart';
import '../logic/year_budget.dart';
import '../logic/money.dart';
import '../logic/text_pdf.dart';
import '../logic/upcoming.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'car_log_screen.dart';
import 'costs_screen.dart';
import 'home_cost_screen.dart';
import 'household_tax_screen.dart';
import 'incomplete_screen.dart';
import 'inventory_screen.dart';
import 'key_tiles.dart';
import 'cancel_sim_screen.dart';
import 'renegotiate_screen.dart';
import 'rental_screen.dart';
import 'reviews_money_section.dart';
import 'reviews_renegotiate_section.dart';
import 'shopping_screen.dart';
import 'theme.dart';
import 'tour_screen.dart';

/// Les bilans tirés des éléments : carnet d'entretien, ce que coûte la maison, contrats à regarder.
class ReviewsScreen extends StatelessWidget {
  const ReviewsScreen({
    super.key,
    required this.items,
    this.settings,
    this.papers,
    this.sharer = const SystemFileSharer(),
  });

  final ItemsController items;
  final SettingsController? settings;

  /// Dossiers de papiers, pour les avis d'impôt manquants.
  final PapersController? papers;
  final FileSharer sharer;

  /// Nombre de jours que couvre le résumé pour un aidant.
  static const summaryDays = 30;

  String _kind(AppLocalizations pTexts, DueKind pKind) => switch (pKind) {
    DueKind.renewal => pTexts.summaryKindRenewal,
    DueKind.notice => pTexts.summaryKindNotice,
    DueKind.maintenance => pTexts.summaryKindMaintenance,
    DueKind.expiry => pTexts.summaryKindExpiry,
    DueKind.endOfLife => pTexts.summaryKindEndOfLife,
    DueKind.promoEnd => pTexts.summaryKindPromoEnd,
    DueKind.mileage => pTexts.summaryKindMileage,
  };

  /// Les échéances des trente prochains jours en PDF, à envoyer à un proche qui aide.
  Future<void> _shareSummary(AppLocalizations pTexts, String pLocale) async {
    final vEvents = upcomingWithin(items.items, items.now, summaryDays);
    final vLines = [
      if (vEvents.isEmpty) pTexts.summaryNone(summaryDays),
      for (final vEvent in vEvents)
        pTexts.summaryLine(
          DateFormat.yMMMMd(pLocale).format(vEvent.date),
          vEvent.item.name,
          _kind(pTexts, vEvent.kind),
        ),
    ];
    final vBytes = await buildTextPdf(pTexts.summaryPdfTitle(summaryDays), vLines);
    await sharer.shareBytes('echeances-30-jours.pdf', vBytes, pMime: 'application/pdf');
  }

  /// Coût de l'année, économies, échéances proches et éléments à compléter, en tuiles.
  Widget _figures(BuildContext pContext, AppLocalizations pTexts) {
    final vColors = JalonColors.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vFigures = reviewFigures(items.items, items.now);
    final vBudget = settings == null
        ? null
        : provisionFor(
            bigExpensesOfYear(
              items.items,
              items.now.year,
              pRental: settings!.rental,
              pInstallmentCents: settings!.taxInstallmentCents,
            ),
            items.now.year,
            items.now,
          );

    return KeyTileGrid(
      tiles: [
        KeyTile(
          icon: Icons.payments_outlined,
          label: pTexts.tileYearly,
          value: formatMoney(vFigures.yearlyCents, pLanguage: vLanguage),
          valueKey: const Key('tile-yearly'),
        ),
        KeyTile(
          icon: Icons.savings_outlined,
          label: pTexts.tileSaved,
          value: formatMoney(vFigures.savedYearlyCents, pLanguage: vLanguage),
          color: vColors.upkeep,
          valueKey: const Key('tile-saved'),
        ),
        KeyTile(
          icon: Icons.event_outlined,
          label: pTexts.tileUpcoming,
          value: '${vFigures.upcoming}',
          detail: pTexts.tileUpcomingCount(vFigures.upcoming),
          color: vColors.warranty,
          valueKey: const Key('tile-upcoming'),
        ),
        KeyTile(
          icon: Icons.edit_note_outlined,
          label: pTexts.tileIncomplete,
          value: '${vFigures.incomplete}',
          color: vColors.muted,
          valueKey: const Key('tile-incomplete'),
        ),
        if (vBudget != null && vBudget.totalCents > 0) ...[
          KeyTile(
            icon: Icons.account_balance_wallet_outlined,
            label: pTexts.tileProvision,
            value: formatMoney(vBudget.monthlyCents, pLanguage: vLanguage),
            detail: pTexts.tileProvisionDetail,
            color: vColors.subscription,
            valueKey: const Key('tile-provision'),
          ),
          KeyTile(
            icon: Icons.hourglass_bottom_outlined,
            label: pTexts.tileRemaining,
            value: formatMoney(vBudget.remainingCents, pLanguage: vLanguage),
            color: vColors.muted,
            valueKey: const Key('tile-remaining'),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vNavigator = Navigator.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.reviewsTitle)),
      body: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: _figures(pContext, vTexts),
          ),
          if (papers != null && settings != null)
            ReviewsMoneySection(papers: papers!, settings: settings!),
          ReviewsRenegotiateSection(items: items.items, now: items.now),
          ListTile(
            key: const Key('review-car'),
            leading: const Icon(Icons.directions_car_outlined),
            title: Text(vTexts.carLogTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => vNavigator.push(
              MaterialPageRoute<void>(
                builder: (_) => CarLogScreen(items: items, settings: settings),
              ),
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
          if (settings case final SettingsController vSettings)
            ListTile(
              key: const Key('review-tax'),
              leading: const Icon(Icons.account_balance_outlined),
              title: Text(vTexts.taxTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => vNavigator.push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      HouseholdTaxScreen(items: items, settings: vSettings, papers: papers),
                ),
              ),
            ),
          if (settings case final SettingsController vSettings)
            ListTile(
              key: const Key('review-rental'),
              leading: const Icon(Icons.real_estate_agent_outlined),
              title: Text(vTexts.rentalTitle),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => vNavigator.push(
                MaterialPageRoute<void>(
                  builder: (_) => RentalScreen(
                    settings: vSettings,
                    now: items.now,
                    items: items,
                    sharer: sharer,
                  ),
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
            key: const Key('review-cancel-sim'),
            leading: const Icon(Icons.content_cut_outlined),
            title: Text(vTexts.cancelSimTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => vNavigator.push(
              MaterialPageRoute<void>(builder: (_) => CancelSimScreen(items: items)),
            ),
          ),
          ListTile(
            key: const Key('review-shopping'),
            leading: const Icon(Icons.shopping_basket_outlined),
            title: Text(vTexts.shoppingTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => vNavigator.push(
              MaterialPageRoute<void>(builder: (_) => ShoppingScreen(items: items)),
            ),
          ),
          ListTile(
            key: const Key('review-costs'),
            leading: const Icon(Icons.payments_outlined),
            title: Text(vTexts.costsTitle),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                vNavigator.push(MaterialPageRoute<void>(builder: (_) => CostsScreen(items: items))),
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
            key: const Key('review-summary'),
            leading: const Icon(Icons.picture_as_pdf_outlined),
            title: Text(vTexts.summaryTitle),
            subtitle: Text(vTexts.summaryHint),
            onTap: () => _shareSummary(vTexts, vLocale),
          ),
          ListTile(
            key: const Key('review-tour'),
            leading: const Icon(Icons.explore_outlined),
            title: Text(vTexts.tourOpen),
            trailing: const Icon(Icons.chevron_right),
            onTap: () =>
                vNavigator.push(MaterialPageRoute<void>(builder: (_) => const TourScreen())),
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
