import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/receipt_reader.dart';
import '../logic/tax_receipts.dart';

/// Libellé d'une famille de reçus.
String receiptKindLabel(AppLocalizations pTexts, ReceiptKind pKind) => switch (pKind) {
  ReceiptKind.donation => pTexts.receiptDonation,
  ReceiptKind.homeHelp => pTexts.receiptHomeHelp,
  ReceiptKind.childcare => pTexts.receiptChildcare,
};

/// Un reçu à noter : sa famille, son jour, son montant et un mot pour le retrouver.
typedef ReceiptChoice = ({ReceiptKind kind, DateTime date, int cents, String label});

/// Demande un reçu à ranger, daté par défaut de [pToday] ; null quand on renonce ou que la saisie
/// est inutilisable.
Future<ReceiptChoice?> askReceipt(
  BuildContext pContext,
  DateTime pToday, {
  Future<String?> Function()? pReadPhoto,
}) => showDialog<ReceiptChoice>(
  context: pContext,
  builder: (_) => _ReceiptDialog(today: pToday, readPhoto: pReadPhoto),
);

class _ReceiptDialog extends StatefulWidget {
  const _ReceiptDialog({required this.today, this.readPhoto});

  final DateTime today;
  final Future<String?> Function()? readPhoto;

  @override
  State<_ReceiptDialog> createState() => _ReceiptDialogState();
}

class _ReceiptDialogState extends State<_ReceiptDialog> {
  final _amount = TextEditingController();
  final _label = TextEditingController();
  late DateTime _date = widget.today;
  ReceiptKind _kind = ReceiptKind.donation;
  String? _photoMessage;

  @override
  void dispose() {
    _amount.dispose();
    _label.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final vPicked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(widget.today.year - 6),
      lastDate: DateTime(widget.today.year + 1, 12, 31),
    );
    if (vPicked != null) {
      setState(() => _date = vPicked);
    }
  }

  /// Photo du reçu : famille, date, montant et émetteur remplissent le formulaire, à vérifier.
  Future<void> _fromPhoto(AppLocalizations pTexts) async {
    final vText = await widget.readPhoto!();
    if (!mounted || vText == null) {
      return;
    }
    final vGuess = readReceipt(vText, widget.today);
    setState(() {
      if (vGuess.isEmpty) {
        _photoMessage = pTexts.receiptPhotoNothing;

        return;
      }
      _kind = vGuess.kind ?? _kind;
      _date = vGuess.date ?? _date;
      if (vGuess.cents case final int vCents) {
        _amount.text = (vCents / 100).toStringAsFixed(2).replaceAll('.', ',');
      }
      if (vGuess.label case final String vLabel when _label.text.isEmpty) {
        _label.text = vLabel;
      }
      _photoMessage = pTexts.receiptPhotoCheck;
    });
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return AlertDialog(
      title: Text(vTexts.receiptAdd),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              children: [
                for (final vKind in ReceiptKind.values)
                  ChoiceChip(
                    key: Key('receipt-kind-${vKind.name}'),
                    label: Text(receiptKindLabel(vTexts, vKind)),
                    selected: _kind == vKind,
                    onSelected: (_) => setState(() => _kind = vKind),
                  ),
              ],
            ),
            if (widget.readPhoto != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('receipt-photo'),
                  onPressed: () => _fromPhoto(vTexts),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(vTexts.receiptPhoto),
                ),
              ),
            if (_photoMessage case final vMessage?)
              Text(vMessage, key: const Key('receipt-photo-message')),
            TextField(
              key: const Key('receipt-amount'),
              controller: _amount,
              decoration: InputDecoration(labelText: vTexts.receiptAmountField),
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
            ),
            TextField(
              key: const Key('receipt-label'),
              controller: _label,
              decoration: InputDecoration(labelText: vTexts.receiptLabelField),
            ),
            TextButton.icon(
              key: const Key('receipt-date'),
              onPressed: _pickDate,
              icon: const Icon(Icons.event_outlined),
              label: Text(DateFormat.yMd(vLanguage).format(_date)),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(pContext).pop(), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('receipt-save'),
          onPressed: () {
            final vCents = parseCents(_amount.text);
            Navigator.of(pContext).pop(
              vCents == null || vCents <= 0
                  ? null
                  : (kind: _kind, date: _date, cents: vCents, label: _label.text.trim()),
            );
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
