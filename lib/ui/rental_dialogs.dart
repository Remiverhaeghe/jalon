import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/invoice_reader.dart';
import '../logic/money.dart';
import '../logic/rental.dart';
import '../logic/rental_reminder.dart';
import '../storage/proof_store.dart';

/// Nom et type d'un logement ; null si on annule.
Future<RentalUnit?> askRentalUnit(BuildContext pContext, RentalUnit pUnit) =>
    showDialog<RentalUnit>(
      context: pContext,
      builder: (_) => _UnitDialog(unit: pUnit),
    );

/// Zone de la date limite de la déclaration en ligne ; null si on annule.
Future<DeclarationZone?> askDeclarationZone(BuildContext pContext) {
  final vTexts = AppLocalizations.of(pContext);

  return showDialog<DeclarationZone>(
    context: pContext,
    builder: (pDialog) => SimpleDialog(
      title: Text(vTexts.rentalReminderZone),
      children: [
        for (final (vZone, vLabel) in [
          (DeclarationZone.first, vTexts.rentalZoneFirst),
          (DeclarationZone.second, vTexts.rentalZoneSecond),
          (DeclarationZone.third, vTexts.rentalZoneThird),
        ])
          SimpleDialogOption(
            key: Key('rental-zone-${vZone.name}'),
            onPressed: () => Navigator.pop(pDialog, vZone),
            child: Text(vLabel),
          ),
      ],
    ),
  );
}

/// Loyers d'une année, en centimes ; null si on annule.
Future<int?> askRent(BuildContext pContext, int pYear, int pCents) => showDialog<int>(
  context: pContext,
  builder: (_) => _RentDialog(year: pYear, cents: pCents),
);

/// Une dépense du logement ; null si on annule. Avec [pProofs], une photo de facture remplit le
/// montant, la date et le libellé.
Future<RentalExpense?> askRentalExpense(
  BuildContext pContext,
  RentalExpense pExpense, {
  ProofStore? pProofs,
  DateTime? pNow,
}) => showDialog<RentalExpense>(
  context: pContext,
  builder: (_) => _ExpenseDialog(expense: pExpense, proofs: pProofs, now: pNow),
);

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
  late final _price = TextEditingController(
    text: widget.unit.priceCents == 0 ? '' : plainEuros(widget.unit.priceCents),
  );
  late var _kind = widget.unit.kind;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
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
          TextField(
            key: const Key('rental-unit-price'),
            controller: _price,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(labelText: vTexts.rentalUnitPrice),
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
                RentalUnit(
                  id: widget.unit.id,
                  name: vName,
                  kind: _kind,
                  priceCents: parseCents(_price.text) ?? 0,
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
  const _ExpenseDialog({required this.expense, this.proofs, this.now});

  final RentalExpense expense;
  final ProofStore? proofs;
  final DateTime? now;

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
  late var _proof = widget.expense.proof;

  /// Joint la facture (photo, PDF ou scan), rangée chiffrée avec les pièces jointes de l'appli.
  Future<void> _attachInvoice(AppLocalizations pTexts, ProofStore pStore) async {
    final vSource = await showModalBottomSheet<ProofSource>(
      context: context,
      builder: (pSheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final (vPick, vIcon, vLabel) in [
              (ProofSource.camera, Icons.photo_camera_outlined, pTexts.proofCamera),
              (ProofSource.gallery, Icons.photo_library_outlined, pTexts.proofGallery),
              (ProofSource.pdf, Icons.picture_as_pdf_outlined, pTexts.proofPdf),
              (ProofSource.scan, Icons.document_scanner_outlined, pTexts.proofScan),
            ])
              ListTile(
                key: Key('rental-attach-${vPick.name}'),
                leading: Icon(vIcon),
                title: Text(vLabel),
                onTap: () => Navigator.pop(pSheet, vPick),
              ),
          ],
        ),
      ),
    );
    if (vSource == null) {
      return;
    }
    final vName = await pStore.add(widget.expense.id, vSource);
    if (vName != null && mounted) {
      setState(() => _proof = vName);
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _label.dispose();
    super.dispose();
  }

  /// Prend ou choisit la photo d'une facture et remplit ce qui a été lu ; rien n'est enregistré
  /// avant « Enregistrer ».
  Future<void> _fillFromInvoice(AppLocalizations pTexts, ProofStore pStore) async {
    final vMessenger = ScaffoldMessenger.of(context);
    final vSource = await showModalBottomSheet<ProofSource>(
      context: context,
      builder: (pSheet) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const Key('rental-invoice-camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(pTexts.proofCamera),
              onTap: () => Navigator.pop(pSheet, ProofSource.camera),
            ),
            ListTile(
              key: const Key('rental-invoice-gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(pTexts.proofGallery),
              onTap: () => Navigator.pop(pSheet, ProofSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (vSource == null) {
      return;
    }
    final vText = await pStore.readPhoto(vSource);
    final vGuess = vText == null
        ? const InvoiceGuess()
        : readInvoice(vText, widget.now ?? DateTime.now());
    if (!mounted) {
      return;
    }
    if (vGuess.isEmpty) {
      vMessenger.showSnackBar(SnackBar(content: Text(pTexts.invoiceNothing)));

      return;
    }
    setState(() {
      if (vGuess.amountCents case final int vCents) {
        _amount.text = plainEuros(vCents);
      }
      _paidOn = vGuess.date ?? _paidOn;
      if (vGuess.vendor case final String vVendor when _label.text.trim().isEmpty) {
        _label.text = vVendor;
      }
    });
    vMessenger.showSnackBar(SnackBar(content: Text(pTexts.invoiceFilled)));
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

    final vProofs = widget.proofs;

    return AlertDialog(
      title: Row(
        children: [
          Expanded(child: Text(vTexts.rentalAddExpense)),
          if (vProofs != null)
            IconButton(
              key: const Key('rental-invoice'),
              tooltip: vTexts.invoiceFillTooltip,
              icon: const Icon(Icons.document_scanner_outlined),
              onPressed: () => _fillFromInvoice(vTexts, vProofs),
            ),
        ],
      ),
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
            if (vProofs != null)
              ListTile(
                key: const Key('rental-expense-invoice'),
                contentPadding: EdgeInsets.zero,
                leading: Icon(_proof == null ? Icons.receipt_long_outlined : Icons.lock_outline),
                title: Text(
                  _proof == null ? vTexts.rentalInvoiceNone : vTexts.rentalInvoiceAttached,
                ),
                trailing: _proof == null
                    ? TextButton(
                        key: const Key('rental-invoice-attach'),
                        onPressed: () => _attachInvoice(vTexts, vProofs),
                        child: Text(vTexts.rentalInvoiceAttach),
                      )
                    : IconButton(
                        key: const Key('rental-invoice-remove'),
                        tooltip: vTexts.rentalInvoiceRemove,
                        icon: const Icon(Icons.close),
                        onPressed: () => setState(() => _proof = null),
                      ),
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
                  proof: _proof,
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
