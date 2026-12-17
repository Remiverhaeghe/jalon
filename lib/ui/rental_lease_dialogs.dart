import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/rental_lease.dart';
import 'rental_dialogs.dart' show plainEuros;

/// Le bail d'un logement ; null si on annule.
Future<RentalLease?> askLease(BuildContext pContext, RentalLease pLease) => showDialog<RentalLease>(
  context: pContext,
  builder: (_) => _LeaseDialog(lease: pLease),
);

/// Nom et adresse du bailleur ; null si on annule.
Future<Landlord?> askLandlord(BuildContext pContext, Landlord pLandlord) {
  final vTexts = AppLocalizations.of(pContext);
  final vName = TextEditingController(text: pLandlord.name);
  final vAddress = TextEditingController(text: pLandlord.address);

  return showDialog<Landlord>(
    context: pContext,
    builder: (pDialog) => AlertDialog(
      title: Text(vTexts.leaseLandlordTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            key: const Key('landlord-name'),
            controller: vName,
            decoration: InputDecoration(labelText: vTexts.leaseLandlordName),
          ),
          TextField(
            key: const Key('landlord-address'),
            controller: vAddress,
            decoration: InputDecoration(labelText: vTexts.leaseAddress),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pDialog), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('landlord-save'),
          onPressed: () {
            if (vName.text.trim().isNotEmpty) {
              Navigator.pop(
                pDialog,
                Landlord(name: vName.text.trim(), address: vAddress.text.trim()),
              );
            }
          },
          child: Text(vTexts.save),
        ),
      ],
    ),
  );
}

/// Le nouvel IRL du trimestre de référence ; null si on annule.
Future<double?> askIrl(BuildContext pContext, RentalLease pLease) {
  final vTexts = AppLocalizations.of(pContext);
  final vField = TextEditingController();
  final vLanguage = Localizations.localeOf(pContext).languageCode;

  return showDialog<double>(
    context: pContext,
    builder: (pDialog) => StatefulBuilder(
      builder: (pState, pSetState) {
        final vNew = double.tryParse(vField.text.trim().replaceAll(',', '.'));
        final vRent = vNew == null ? null : revisedRent(pLease.rentCents, pLease.irl, vNew);

        return AlertDialog(
          title: Text(vTexts.leaseIrlTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(vTexts.leaseIrlHelp(pLease.irl?.toString() ?? '—')),
              TextField(
                key: const Key('lease-irl-new'),
                controller: vField,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(labelText: vTexts.leaseIrlNew),
                onChanged: (_) => pSetState(() {}),
              ),
              if (vRent != null) ...[
                const SizedBox(height: 8),
                Text(
                  vTexts.leaseIrlResult(formatMoney(vRent, pLanguage: vLanguage)),
                  key: const Key('lease-irl-result'),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(pDialog), child: Text(vTexts.cancel)),
            FilledButton(
              key: const Key('lease-irl-save'),
              onPressed: vNew == null || vNew <= 0 ? null : () => Navigator.pop(pDialog, vNew),
              child: Text(vTexts.save),
            ),
          ],
        );
      },
    ),
  );
}

/// Le mois de la quittance, parmi les douze derniers ; null si on annule.
Future<DateTime?> askReceiptMonth(BuildContext pContext, DateTime pNow) {
  final vTexts = AppLocalizations.of(pContext);
  final vFormat = DateFormat.yMMMM(Localizations.localeOf(pContext).toString());

  return showDialog<DateTime>(
    context: pContext,
    builder: (pDialog) => SimpleDialog(
      title: Text(vTexts.leaseReceiptMonth),
      children: [
        for (var vBack = 0; vBack < 12; vBack++)
          SimpleDialogOption(
            key: Key('receipt-month-$vBack'),
            onPressed: () => Navigator.pop(pDialog, DateTime(pNow.year, pNow.month - vBack)),
            child: Text(vFormat.format(DateTime(pNow.year, pNow.month - vBack))),
          ),
      ],
    ),
  );
}

class _LeaseDialog extends StatefulWidget {
  const _LeaseDialog({required this.lease});

  final RentalLease lease;

  @override
  State<_LeaseDialog> createState() => _LeaseDialogState();
}

class _LeaseDialogState extends State<_LeaseDialog> {
  late final _tenant = TextEditingController(text: widget.lease.tenant);
  late final _address = TextEditingController(text: widget.lease.address);
  late final _rent = TextEditingController(text: _euros(widget.lease.rentCents));
  late final _charges = TextEditingController(text: _euros(widget.lease.chargesCents));
  late final _deposit = TextEditingController(text: _euros(widget.lease.depositCents));
  late final _irl = TextEditingController(text: widget.lease.irl?.toString() ?? '');
  late var _start = widget.lease.start;
  late var _end = widget.lease.end;
  late var _insurance = widget.lease.tenantInsuranceUntil;

  static String _euros(int pCents) => pCents == 0 ? '' : plainEuros(pCents);

  @override
  void dispose() {
    for (final vField in [_tenant, _address, _rent, _charges, _deposit, _irl]) {
      vField.dispose();
    }
    super.dispose();
  }

  Future<DateTime?> _pick(DateTime? pInitial) => showDatePicker(
    context: context,
    initialDate: pInitial ?? _start,
    firstDate: DateTime(2000),
    lastDate: DateTime(2100),
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vDate = DateFormat.yMMMd(Localizations.localeOf(pContext).toString());
    Widget dateRow(String pLabel, DateTime? pValue, ValueChanged<DateTime?> pSet, {Key? pKey}) =>
        ListTile(
          key: pKey,
          contentPadding: EdgeInsets.zero,
          title: Text(pLabel),
          subtitle: Text(pValue == null ? '—' : vDate.format(pValue)),
          trailing: const Icon(Icons.event),
          onTap: () async {
            final vPicked = await _pick(pValue);
            if (vPicked != null) {
              setState(() => pSet(vPicked));
            }
          },
        );
    TextField money(Key pKey, TextEditingController pField, String pLabel) => TextField(
      key: pKey,
      controller: pField,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: pLabel),
    );

    return AlertDialog(
      title: Text(vTexts.leaseTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('lease-tenant'),
              controller: _tenant,
              decoration: InputDecoration(labelText: vTexts.leaseTenant),
            ),
            TextField(
              key: const Key('lease-address'),
              controller: _address,
              decoration: InputDecoration(labelText: vTexts.leaseAddress),
            ),
            money(const Key('lease-rent'), _rent, vTexts.leaseRent),
            money(const Key('lease-charges'), _charges, vTexts.leaseCharges),
            money(const Key('lease-deposit'), _deposit, vTexts.leaseDeposit),
            TextField(
              key: const Key('lease-irl'),
              controller: _irl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(labelText: vTexts.leaseIrl),
            ),
            dateRow(vTexts.leaseStart, _start, (pDate) => _start = pDate ?? _start),
            dateRow(
              vTexts.leaseInsurance,
              _insurance,
              (pDate) => _insurance = pDate,
              pKey: const Key('lease-insurance'),
            ),
            dateRow(vTexts.leaseEnd, _end, (pDate) => _end = pDate, pKey: const Key('lease-end')),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('lease-save'),
          onPressed: () {
            final vRent = parseCents(_rent.text);
            if (_tenant.text.trim().isEmpty || vRent == null || vRent <= 0) {
              return;
            }
            Navigator.pop(
              pContext,
              RentalLease(
                unitId: widget.lease.unitId,
                tenant: _tenant.text.trim(),
                address: _address.text.trim(),
                start: _start,
                end: _end,
                rentCents: vRent,
                chargesCents: parseCents(_charges.text) ?? 0,
                depositCents: parseCents(_deposit.text) ?? 0,
                irl: double.tryParse(_irl.text.trim().replaceAll(',', '.')),
                tenantInsuranceUntil: _insurance,
              ),
            );
          },
          child: Text(vTexts.save),
        ),
      ],
    );
  }
}
