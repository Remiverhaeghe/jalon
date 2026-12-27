import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/declaration_checklist.dart';
import '../logic/due.dart';
import '../logic/installment_check.dart';
import '../logic/money.dart';
import '../logic/rental_reminder.dart';
import '../logic/tax_installment.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';
import '../state/tax_notice_settings.dart';
import '../storage/file_sharer.dart';
import 'tax_hub_screen.dart';

/// Carte de l'accueil pour les bailleurs : combien d'étapes restent avant de déclarer et la date
/// limite, avec un accès direct à l'écran Impôts. Absente sans logement loué.
class TaxHomeCard extends StatelessWidget {
  const TaxHomeCard({
    super.key,
    required this.items,
    required this.settings,
    this.readPhoto,
    this.sharer = const SystemFileSharer(),
  });

  final ItemsController items;
  final SettingsController settings;
  final Future<String?> Function()? readPhoto;
  final FileSharer sharer;

  @override
  Widget build(BuildContext pContext) {
    if (settings.rental.units.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);
    final vYear = items.now.year;
    final vLeft = DeclarationStep.values.length - settings.declarationChecks(vYear).length;
    final vDeadline = nextDeclarationDeadline(items.now, settings.taxZone ?? DeclarationZone.first);
    final vDate = DateFormat.yMMMd(Localizations.localeOf(pContext).toString()).format(vDeadline);

    final vRental = settings.rental;
    final vEstimate = installmentEstimate(
      rentalTaxableBase(vRental, referenceYear(vRental, vYear)),
      settings.taxRatePercent,
      pSpouseRate: settings.taxRateSpousePercent,
      pSpouseSharePercent: settings.taxSpouseSharePercent,
    );
    final vCheck = settings.taxRatePercent > 0
        ? checkInstallment(settings.taxInstallmentCents, vEstimate)
        : InstallmentCheck.unknown;
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Card(
      child: ListTile(
        key: const Key('home-tax-card'),
        leading: const Icon(Icons.account_balance_outlined),
        title: Text(vTexts.homeTaxTitle(vYear)),
        subtitle: Text(
          [
            vLeft == 0
                ? vTexts.homeTaxReady(vDate, daysUntil(vDeadline, items.now))
                : vTexts.homeTaxLeft(vLeft, vDate, daysUntil(vDeadline, items.now)),
            if (vCheck == InstallmentCheck.tooLow)
              vTexts.homeTaxInstallmentLow(money(settings.taxInstallmentCents), money(vEstimate)),
            if (vCheck == InstallmentCheck.tooHigh)
              vTexts.homeTaxInstallmentHigh(money(settings.taxInstallmentCents), money(vEstimate)),
          ].join('\n'),
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.of(pContext).push(
          MaterialPageRoute<void>(
            builder: (_) => TaxHubScreen(
              items: items,
              settings: settings,
              readPhoto: readPhoto,
              sharer: sharer,
            ),
          ),
        ),
      ),
    );
  }
}
