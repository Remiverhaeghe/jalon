import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/rental.dart';

/// Nom et type d'un logement ; null si on annule.
Future<RentalUnit?> askRentalUnit(BuildContext pContext, RentalUnit pUnit) =>
    showDialog<RentalUnit>(context: pContext, builder: (_) => _UnitDialog(unit: pUnit));

/// Loyers d'une année, en centimes ; null si on annule.
Future<int?> askRent(BuildContext pContext, int pYear, int pCents) => showDialog<int>(
  context: pContext,
  builder: (_) => _RentDialog(year: pYear, cents: pCents),
);

/// Une dépense du logement ; null si on annule.
Future<RentalExpense?> askRentalExpense(BuildContext pContext, RentalExpense pExpense) =>
    showDialog<RentalExpense>(context: pContext, builder: (_) => _ExpenseDialog(expense: pExpense));

/// Montant écrit en centimes, sans décimales inutiles (« 38,40 », « 120 »).
String plainEuros(int pCents) {
  final vText = '${pCents ~/ 100},${(pCents % 100).toString().padLeft(2, '0')}';

  return vText.endsWith(',00') ? vText.substring(0, vText.length - 3) : vText;
}

class _UnitDialog extends StatefulWidget {
  const _UnitDialog({required this.unit});

  final RentalUnit unit;

  @override
  State<_UnitDialog> createState() => _UnitDialogState();
}

class _UnitDialogState extends State<_UnitDialog> {
  late final _name = TextEditingController(text: widget.unit.name);
  late var _kind = widget.unit.kind;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.rentalAddUnit),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('rental-unit-name'),
            controller: _name,
            autofocus: true,
            decoration: InputDecoration(labelText: vTexts.rentalUnitName),
          ),
          const SizedBox(height: 12),
          SegmentedButton<RentalKind>(
            key: const Key('rental-unit-kind'),
            segments: [
              ButtonSegment(
                value: RentalKind.unfurnished,
                icon: const Icon(Icons.home_outlined),
                label: Text(vTexts.rentalUnfurnished),
              ),
              ButtonSegment(
                value: RentalKind.furnished,
                icon: const Icon(Icons.chair_outlined),
                label: Text(vTexts.rentalFurnished),
              ),
            ],
            selected: {_kind},
            onSelectionChanged: (pKinds) => setState(() => _kind = pKinds.single),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('rental-unit-save'),
          onPressed: () {
            final vName = _name.text.trim();
            if (vName.isNotEmpty) {
              Navigator.pop(
                pContext,
                RentalUnit(id: widget.unit.id, name: vName, kind: _kind),
              );
            }
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}

class _RentDialog extends StatefulWidget {
  const _RentDialog({required this.year, required this.cents});

  final int year;
  final int cents;

  @override
  State<_RentDialog> createState() => _RentDialogState();
}

class _RentDialogState extends State<_RentDialog> {
  late final _amount = TextEditingController(
    text: widget.cents == 0 ? '' : plainEuros(widget.cents),
  );

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      content: TextField(
        key: const Key('rental-rent'),
        controller: _amount,
        autofocus: true,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(labelText: vTexts.rentalRentsLabel(widget.year)),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('rental-rent-save'),
          onPressed: () => Navigator.pop(pContext, parseCents(_amount.text) ?? 0),
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}

class _ExpenseDialog extends StatefulWidget {
  const _ExpenseDialog({required this.expense});

  final RentalExpense expense;

  @override
  State<_ExpenseDialog> createState() => _ExpenseDialogState();
}

class _ExpenseDialogState extends State<_ExpenseDialog> {
  late var _kind = widget.expense.kind;
  late var _paidOn = widget.expense.paidOn;
  late final _amount = TextEditingController(
    text: widget.expense.amountCents == 0 ? '' : plainEuros(widget.expense.amountCents),
  );
  late final _label = TextEditingController(text: widget.expense.label);

  @override
  void dispose() {
    _amount.dispose();
    _label.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final vPicked = await showDatePicker(
      context: context,
      initialDate: _paidOn,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (vPicked != null) {
      setState(() => _paidOn = vPicked);
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).toString();

    return AlertDialog(
      title: Text(vTexts.rentalAddExpense),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            DropdownButtonFormField<RentalExpenseKind>(
              key: const Key('rental-expense-kind'),
              initialValue: _kind,
              isExpanded: true,
              decoration: InputDecoration(labelText: vTexts.rentalExpenseKind),
              items: [
                for (final vKind in RentalExpenseKind.values)
                  DropdownMenuItem(value: vKind, child: Text(vTexts.rentalKindName(vKind.name))),
              ],
              onChanged: (pKind) => setState(() => _kind = pKind ?? _kind),
            ),
            const SizedBox(height: 8),
            Text(
              vTexts.rentalKindHelp(_kind.name),
              key: const Key('rental-expense-help'),
              style: Theme.of(pContext).textTheme.bodySmall,
            ),
            TextField(
              key: const Key('rental-expense-amount'),
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: vTexts.rentalExpenseAmount),
            ),
            TextField(
              key: const Key('rental-expense-label'),
              controller: _label,
              decoration: InputDecoration(labelText: vTexts.rentalExpenseLabel),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(vTexts.rentalExpensePaid(DateFormat.yMMMMd(vLanguage).format(_paidOn))),
              trailing: TextButton(onPressed: _pickDate, child: Text(vTexts.pickDate)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('rental-expense-save'),
          onPressed: () {
            final vCents = parseCents(_amount.text);
            if (vCents != null && vCents > 0) {
              Navigator.pop(
                pContext,
                RentalExpense(
                  id: widget.expense.id,
                  unitId: widget.expense.unitId,
                  kind: _kind,
                  amountCents: vCents,
                  paidOn: _paidOn,
                  label: _label.text.trim(),
                ),
              );
            }
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
