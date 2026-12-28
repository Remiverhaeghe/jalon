import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/key_figures.dart';
import '../logic/loan_rental.dart';
import '../logic/loans.dart';
import '../logic/money.dart';
import '../logic/rental.dart';
import '../logic/rental_reminder.dart';
import '../logic/rental_tax.dart';
import '../logic/property_tax.dart';
import '../logic/rental_yield.dart';
import '../logic/vacancy.dart';
import '../logic/text_pdf.dart';
import '../state/items_controller.dart';
import '../state/loans_store.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'key_tiles.dart';
import 'rental_accounting_export.dart';
import 'rental_dialogs.dart';
import 'rental_inspection_section.dart';
import 'rental_copro_section.dart';
import 'landlord_calendar_section.dart';
import 'rental_lease_section.dart';
import 'rental_deficit_card.dart';
import 'rental_pdf.dart';
import 'theme.dart';
import 'expandable_text.dart';

/// Logements loués : loyers et dépenses de chaque logement, puis ce qu'il faut déclarer pour
/// l'année choisie (lignes de la 2044, déficit, micro ou réel ; partage des dépenses en meublé).
class RentalScreen extends StatefulWidget {
  const RentalScreen({
    super.key,
    required this.settings,
    required this.now,
    this.items,
    this.sharer = const SystemFileSharer(),
  });

  final SettingsController settings;
  final DateTime now;

  /// Échéances, pour y poser le rappel de déclaration ; sans elles, pas de rappel.
  final ItemsController? items;

  /// Partage de la fiche PDF ; remplacé par un faux dans les tests.
  final FileSharer sharer;

  @override
  State<RentalScreen> createState() => _RentalScreenState();
}

class _RentalScreenState extends State<RentalScreen> {
  /// Année des revenus : celle qui se déclare au printemps suivant.
  late var _year = widget.now.year;

  SettingsController get _settings => widget.settings;

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  Future<void> _addUnit() async {
    final vUnit = await askRentalUnit(context, RentalUnit(id: _newId(), name: ''));
    if (vUnit != null) {
      await _settings.setRental(_settings.rental.withUnit(vUnit));
    }
  }

  Future<void> _editRent(RentalUnit pUnit) async {
    final vCents = await askRent(context, _year, _settings.rental.rentOf(pUnit.id, _year));
    if (vCents != null) {
      await _settings.setRental(_settings.rental.withRent(pUnit.id, _year, vCents));
    }
  }

  Future<void> _addExpense(RentalUnit pUnit) async {
    final vToday = widget.now;
    final vExpense = await askRentalExpense(
      context,
      pProofs: widget.items?.proofs,
      pNow: widget.now,
      RentalExpense(
        id: _newId(),
        unitId: pUnit.id,
        kind: RentalExpenseKind.repair,
        amountCents: 0,
        paidOn: vToday.year == _year
            ? DateTime(vToday.year, vToday.month, vToday.day)
            : DateTime(_year, 12, 31),
      ),
    );
    if (vExpense != null) {
      await _settings.setRental(_settings.rental.withExpense(vExpense));
    }
  }

  Future<void> _editExpense(RentalExpense pExpense) async {
    final vExpense = await askRentalExpense(
      context,
      pExpense,
      pProofs: widget.items?.proofs,
      pNow: widget.now,
    );
    if (vExpense != null) {
      await _settings.setRental(_settings.rental.withExpense(vExpense));
    }
  }

  Future<void> _removeUnit(AppLocalizations pTexts, RentalUnit pUnit) async {
    final vOk = await showDialog<bool>(
      context: context,
      builder: (pDialog) => AlertDialog(
        content: Text(pTexts.rentalRemoveUnitConfirm(pUnit.name)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(pDialog), child: Text(pTexts.cancel)),
          FilledButton(
            key: const Key('rental-remove-ok'),
            onPressed: () => Navigator.pop(pDialog, true),
            child: Text(pTexts.rentalRemoveUnit),
          ),
        ],
      ),
    );
    if (vOk ?? false) {
      await _settings.setRental(_settings.rental.withoutUnit(pUnit.id));
    }
  }

  /// La fiche de l'année en PDF, à garder ou imprimer pour remplir la déclaration.
  Future<void> _sharePdf(
    AppLocalizations pTexts,
    String pLocale,
    String Function(int) pMoney,
  ) async {
    final vLines = rentalPdfLines(pTexts, _settings.rental, _year, pLocale, pMoney);
    final vBytes = await buildTextPdf(pTexts.rentalPdfTitle(_year), vLines);
    await widget.sharer.shareBytes('logements-$_year.pdf', vBytes, pMime: 'application/pdf');
  }

  /// Pose le rappel annuel de la déclaration dans les échéances, une fois la zone choisie.
  Future<void> _addReminder(AppLocalizations pTexts, ItemsController pItems) async {
    final vMessenger = ScaffoldMessenger.of(context);
    final vZone = await askDeclarationZone(context);
    if (vZone == null) {
      return;
    }
    final vItem = declarationReminder(
      pId: pItems.newId(),
      pName: pTexts.rentalReminderName,
      pNote: pTexts.rentalReminderNote,
      pNow: pItems.now,
      pZone: vZone,
    );
    await pItems.save(vItem);
    if (!mounted) {
      return;
    }
    setState(() {});
    final vDate = DateFormat.yMMMMd(Localizations.localeOf(context).toString());
    vMessenger.showSnackBar(
      SnackBar(
        content: Text(
          pTexts.rentalReminderAdded(vDate.format(nextDeclarationDeadline(pItems.now, vZone))),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vLocale = Localizations.localeOf(pContext).toString();
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vItems = widget.items;
    final vHasReminder =
        vItems?.items.any((pItem) => pItem.name == vTexts.rentalReminderName) ?? true;

    return Scaffold(
      appBar: AppBar(
        title: Text(vTexts.rentalTitle),
        actions: [
          if (vItems != null && !vHasReminder)
            IconButton(
              key: const Key('rental-reminder'),
              tooltip: vTexts.rentalReminder,
              icon: const Icon(Icons.alarm_add_outlined),
              onPressed: () => _addReminder(vTexts, vItems),
            ),
          IconButton(
            key: const Key('rental-accounting'),
            tooltip: vTexts.accountingExport,
            icon: const Icon(Icons.work_outline),
            onPressed: () => exportForAccountant(
              pContext,
              pData: _settings.rental,
              pYear: _year,
              pSharer: widget.sharer,
              pMoney: money,
              pProofs: widget.items?.proofs,
            ),
          ),
          IconButton(
            key: const Key('rental-pdf'),
            tooltip: vTexts.rentalPdf,
            icon: const Icon(Icons.picture_as_pdf_outlined),
            onPressed: () => _sharePdf(vTexts, vLocale, money),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('rental-add-unit'),
        onPressed: _addUnit,
        icon: const Icon(Icons.add_home_outlined),
        label: Text(vTexts.rentalAddUnit),
      ),
      body: ListenableBuilder(
        listenable: _settings,
        builder: (pBuilderContext, _) {
          final vData = _settings.rental;
          final vYears = {widget.now.year, widget.now.year - 1, ...vData.years}.toList()
            ..sort((pA, pB) => pB.compareTo(pA));

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: [
              ExpandableText(vTexts.rentalIntro),
              const SizedBox(height: 8),
              LandlordCalendarSection(data: vData, now: widget.now),
              Wrap(
                spacing: 8,
                children: [
                  for (final vYear in vYears)
                    ChoiceChip(
                      key: Key('rental-year-$vYear'),
                      label: Text('$vYear'),
                      selected: vYear == _year,
                      onSelected: (_) => setState(() => _year = vYear),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              if (vData.units.isNotEmpty) _figures(pBuilderContext, vTexts, vData, money),
              if (vData.units.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(vTexts.rentalNoUnit, textAlign: TextAlign.center),
                ),
              for (final vUnit in vData.units) _unitCard(vTexts, vData, vUnit, money),
              if (vData.units.any((pUnit) => pUnit.kind == RentalKind.unfurnished))
                _FoncierCard(lines: foncierReturn(vData, _year), money: money),
              if (vData.units.any((pUnit) => pUnit.kind == RentalKind.unfurnished))
                RentalDeficitCard(data: vData, year: _year, money: money),
              if (vData.units.any((pUnit) => pUnit.kind == RentalKind.furnished))
                _FurnishedCard(summary: furnishedReturn(vData, _year), money: money),
            ],
          );
        },
      ),
    );
  }

  /// Loyers, dépenses et solde de l'année, mois de loyer en retard, en tuiles.
  Widget _figures(
    BuildContext pContext,
    AppLocalizations pTexts,
    RentalData pData,
    String Function(int) pMoney,
  ) {
    final vColors = JalonColors.of(pContext);
    final vFigures = rentalFigures(pData, _year, widget.now);

    return KeyTileGrid(
      tiles: [
        KeyTile(
          icon: Icons.euro,
          label: pTexts.tileRents,
          value: pMoney(vFigures.rents),
          color: vColors.upkeep,
          valueKey: const Key('tile-rents'),
        ),
        KeyTile(
          icon: Icons.construction_outlined,
          label: pTexts.tileExpenses,
          value: pMoney(vFigures.expenses),
          valueKey: const Key('tile-expenses'),
        ),
        KeyTile(
          icon: Icons.account_balance_wallet_outlined,
          label: pTexts.tileBalance,
          value: pMoney(vFigures.balance),
          color: vFigures.balance < 0 ? Theme.of(pContext).colorScheme.error : vColors.warranty,
          valueKey: const Key('tile-balance'),
        ),
        KeyTile(
          icon: Icons.schedule_outlined,
          label: pTexts.tileLate,
          value: '${vFigures.late}',
          color: vFigures.late > 0 ? Theme.of(pContext).colorScheme.error : vColors.muted,
          valueKey: const Key('tile-late'),
        ),
      ],
    );
  }

  Widget _unitCard(
    AppLocalizations pTexts,
    RentalData pData,
    RentalUnit pUnit,
    String Function(int) pMoney,
  ) {
    final vTheme = Theme.of(context);
    final vDate = DateFormat.yMMMd(Localizations.localeOf(context).toString());
    final vWorks = unitWorks(pData, pUnit, _year);
    final vRent = pData.rentOf(pUnit.id, _year);

    return Card(
      key: Key('rental-unit-${pUnit.id}'),
      margin: const EdgeInsets.only(top: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  pUnit.kind == RentalKind.furnished ? Icons.chair_outlined : Icons.home_outlined,
                ),
                const SizedBox(width: 8),
                Expanded(child: Text(pUnit.name, style: vTheme.textTheme.titleMedium)),
                Chip(
                  label: Text(
                    pUnit.kind == RentalKind.furnished
                        ? pTexts.rentalFurnished
                        : pTexts.rentalUnfurnished,
                  ),
                ),
                IconButton(
                  key: Key('rental-remove-${pUnit.id}'),
                  tooltip: pTexts.rentalRemoveUnit,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _removeUnit(pTexts, pUnit),
                ),
              ],
            ),
            ListTile(
              key: Key('rental-rent-${pUnit.id}'),
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.euro),
              title: Text(pTexts.rentalRents(_year, vRent == 0 ? '—' : pMoney(vRent))),
              trailing: const Icon(Icons.edit_outlined),
              onTap: () => _editRent(pUnit),
            ),
            RentalLeaseSection(
              settings: _settings,
              unit: pUnit,
              year: _year,
              now: widget.now,
              sharer: widget.sharer,
              items: widget.items,
            ),
            RentalCoproSection(settings: _settings, unit: pUnit, now: widget.now),
            RentalInspectionSection(
              settings: _settings,
              unit: pUnit,
              now: widget.now,
              sharer: widget.sharer,
              proofs: widget.items?.proofs,
            ),
            for (final vExpense in pData.expensesOf(pUnit.id, _year))
              ListTile(
                key: Key('rental-expense-${vExpense.id}'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                leading: Icon(_kindIcon(vExpense.kind)),
                title: Text(
                  vExpense.label.isEmpty
                      ? pTexts.rentalKindName(vExpense.kind.name)
                      : '${vExpense.label} · ${pTexts.rentalKindName(vExpense.kind.name)}',
                ),
                subtitle: Text(vDate.format(vExpense.paidOn)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(pMoney(vExpense.amountCents)),
                    IconButton(
                      key: Key('rental-expense-remove-${vExpense.id}'),
                      icon: const Icon(Icons.close),
                      onPressed: () =>
                          _settings.setRental(_settings.rental.withoutExpense(vExpense.id)),
                    ),
                  ],
                ),
                onTap: () => _editExpense(vExpense),
              ),
            if (unitYield(pData, pUnit, _year) case final vYield
                when vYield.gross != null || vYield.vacantMonths != null)
              Text(
                [
                  if (vYield.gross != null)
                    pTexts.rentalYield(_year, _percent(vYield.gross!), _percent(vYield.net!)),
                  if (vYield.vacantMonths case final int vMonths when vMonths > 0)
                    pTexts.rentalVacancy(vMonths),
                ].join(' · '),
                key: Key('rental-yield-${pUnit.id}'),
              ),
            if (vacancyOf(pData, pUnit, widget.now) case final Vacancy vVacant)
              Text(
                pTexts.rentalVacantSince(
                  vDate.format(vVacant.since),
                  vVacant.days,
                  pMoney(vVacant.lostRentCents),
                ),
                key: Key('rental-vacant-${pUnit.id}'),
              ),
            if (propertyTaxOf(pData, pUnit, _year) case final vTax when !vTax.isEmpty)
              Text(
                vTax.missing
                    ? pTexts.rentalPropertyTaxMissing(_year, pMoney(vTax.previousCents), _year - 1)
                    : [
                        pTexts.rentalPropertyTax(_year, pMoney(vTax.cents)),
                        if (vTax.change case final double vChange)
                          pTexts.rentalPropertyTaxRise(_signedPercent(vChange), _year - 1),
                        if (vTax.rentShare case final double vShare)
                          pTexts.rentalPropertyTaxShare(_percent(vShare)),
                      ].join(' · '),
                key: Key('rental-property-tax-${pUnit.id}'),
              ),
            if (vWorks.deductible + vWorks.notDeductible > 0)
              Text(
                pTexts.rentalWorks(pMoney(vWorks.deductible), pMoney(vWorks.notDeductible)),
                style: vTheme.textTheme.bodySmall,
              ),
            for (final vLoan in _settings.loans.where((pLoan) => pLoan.rentalUnitId == pUnit.id))
              if (loanInterestExpense(vLoan, _year) case final RentalExpense vInterest)
                TextButton.icon(
                  key: Key('rental-loan-interest-${vLoan.id}'),
                  onPressed: () =>
                      _settings.setRental(_settings.rental.withExpense(vInterest)),
                  icon: const Icon(Icons.percent),
                  label: Text(
                    pTexts.rentalLoanInterest(vLoan.name, pMoney(vInterest.amountCents)),
                  ),
                ),
            TextButton.icon(
              key: Key('rental-add-expense-${pUnit.id}'),
              onPressed: () => _addExpense(pUnit),
              icon: const Icon(Icons.add),
              label: Text(pTexts.rentalAddExpense),
            ),
          ],
        ),
      ),
    );
  }
}

/// Part écrite en pour cent avec une décimale : 0,0623 donne « 6,2 % ».
String _percent(double pShare) => '${(pShare * 100).toStringAsFixed(1).replaceAll('.', ',')} %';

/// Variation écrite avec son signe : 0,087 donne « +8,7 % », -0,02 donne « -2,0 % ».
String _signedPercent(double pShare) => '${pShare >= 0 ? '+' : ''}${_percent(pShare)}';

/// Icône de chaque nature de dépense, pour la reconnaître dans la liste.
IconData _kindIcon(RentalExpenseKind pKind) => switch (pKind) {
  RentalExpenseKind.repair => Icons.handyman_outlined,
  RentalExpenseKind.improvement => Icons.bathtub_outlined,
  RentalExpenseKind.energyRenovation => Icons.energy_savings_leaf_outlined,
  RentalExpenseKind.enlargement => Icons.foundation,
  RentalExpenseKind.tenantCharge => Icons.person_outline,
  RentalExpenseKind.insurance => Icons.shield_outlined,
  RentalExpenseKind.propertyTax => Icons.account_balance_outlined,
  RentalExpenseKind.management => Icons.business_center_outlined,
  RentalExpenseKind.coproProvision => Icons.apartment_outlined,
  RentalExpenseKind.loanInterest => Icons.percent,
  RentalExpenseKind.recoverable => Icons.water_drop_outlined,
};

/// Location vide : les travaux à déclarer en grand, puis les lignes de la 2044 qui ne sont pas
/// vides, le résultat au réel et la comparaison avec le micro-foncier.
class _FoncierCard extends StatelessWidget {
  const _FoncierCard({required this.lines, required this.money});

  final FoncierReturn lines;
  final String Function(int) money;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vTheme = Theme.of(pContext).textTheme;
    final vRows = foncierRows(vTexts, lines);

    return Card(
      key: const Key('rental-foncier'),
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(vTexts.rentalReturnTitle(lines.year), style: vTheme.titleMedium),
            const SizedBox(height: 8),
            Text(
              vTexts.rentalWorksToDeclare(money(lines.works + lines.energyWorks)),
              key: const Key('rental-works-total'),
              style: vTheme.headlineSmall,
            ),
            const SizedBox(height: 8),
            for (final (vLine, vLabel, vAmount) in vRows)
              if (vAmount != 0) Text(vTexts.rentalLine(vLine, vLabel, money(vAmount))),
            if (lines.notDeductible > 0) ...[
              const SizedBox(height: 4),
              Text(vTexts.rentalNotDeductible(money(lines.notDeductible))),
            ],
            const Divider(height: 24),
            if (lines.globalDeficit > 0)
              Text(vTexts.rentalGlobalDeficit(money(lines.globalDeficit)))
            else
              Text(vTexts.rentalProfit(money(lines.realTaxable))),
            if (lines.carriedDeficit > 0) Text(vTexts.rentalCarried(money(lines.carriedDeficit))),
            Text(
              lines.microAllowed
                  ? vTexts.rentalMicro(money(lines.microTaxable))
                  : vTexts.rentalMicroNo,
            ),
            if (lines.rents > 0) ...[
              const SizedBox(height: 8),
              Text(
                lines.realIsBetter ? vTexts.rentalBetterReal : vTexts.rentalBetterMicro,
                key: const Key('rental-advice'),
                style: vTheme.titleSmall,
              ),
            ],
            const SizedBox(height: 8),
            Text(vTexts.rentalCheck, style: vTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}

/// Location meublée : ce qui se déduit dans l'année, ce qui s'amortit, et le micro-BIC.
class _FurnishedCard extends StatelessWidget {
  const _FurnishedCard({required this.summary, required this.money});

  final FurnishedReturn summary;
  final String Function(int) money;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vTheme = Theme.of(pContext).textTheme;

    return Card(
      key: const Key('rental-furnished'),
      margin: const EdgeInsets.only(top: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(vTexts.rentalFurnishedTitle(summary.year), style: vTheme.titleMedium),
            const SizedBox(height: 8),
            Text(vTexts.rentalFurnishedNow(money(summary.deductibleNow))),
            Text(vTexts.rentalFurnishedLater(money(summary.toDepreciate))),
            if (summary.notDeductible > 0)
              Text(vTexts.rentalNotDeductible(money(summary.notDeductible))),
            Text(
              summary.microAllowed
                  ? vTexts.rentalFurnishedMicro(money(summary.microTaxable))
                  : vTexts.rentalFurnishedMicroNo,
            ),
            const SizedBox(height: 8),
            Text(vTexts.rentalCheck, style: vTheme.bodySmall),
          ],
        ),
      ),
    );
  }
}
