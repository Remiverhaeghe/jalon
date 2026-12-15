import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/rental.dart';
import '../logic/rental_tax.dart';
import '../state/settings_controller.dart';
import 'rental_dialogs.dart';

/// Logements loués : loyers et dépenses de chaque logement, puis ce qu'il faut déclarer pour
/// l'année choisie (lignes de la 2044, déficit, micro ou réel ; partage des dépenses en meublé).
class RentalScreen extends StatefulWidget {
  const RentalScreen({super.key, required this.settings, required this.now});

  final SettingsController settings;
  final DateTime now;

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
    final vExpense = await askRentalExpense(context, pExpense);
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

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.rentalTitle)),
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
              Text(vTexts.rentalIntro),
              const SizedBox(height: 8),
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
              if (vData.units.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 24),
                  child: Text(vTexts.rentalNoUnit, textAlign: TextAlign.center),
                ),
              for (final vUnit in vData.units) _unitCard(vTexts, vData, vUnit, money),
              if (vData.units.any((pUnit) => pUnit.kind == RentalKind.unfurnished))
                _FoncierCard(lines: foncierReturn(vData, _year), money: money),
              if (vData.units.any((pUnit) => pUnit.kind == RentalKind.furnished))
                _FurnishedCard(summary: furnishedReturn(vData, _year), money: money),
            ],
          );
        },
      ),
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
            if (vWorks.deductible + vWorks.notDeductible > 0)
              Text(
                pTexts.rentalWorks(pMoney(vWorks.deductible), pMoney(vWorks.notDeductible)),
                style: vTheme.textTheme.bodySmall,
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
    final vRows = [
      ('211', vTexts.rentalLine211, lines.rents),
      ('221', vTexts.rentalLine221, lines.management),
      ('222', vTexts.rentalLine222, lines.flatManagement),
      ('223', vTexts.rentalLine223, lines.insurance),
      ('224', vTexts.rentalLine224, lines.works),
      ('224 bis', vTexts.rentalLine224b, lines.energyWorks),
      ('227', vTexts.rentalLine227, lines.propertyTax),
      ('229', vTexts.rentalLine229, lines.coproProvisions),
      ('250', vTexts.rentalLine250, lines.interest),
    ];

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
