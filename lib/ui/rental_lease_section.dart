import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/rental.dart';
import '../logic/rental_lease.dart';
import '../logic/rental_payments.dart';
import '../logic/text_pdf.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'rental_lease_dialogs.dart';

/// Le bail d'un logement dans sa fiche : locataire et loyer, révision à l'IRL, régularisation des
/// charges de l'année, dépôt de garantie, assurance du locataire, et quittance du mois en PDF.
class RentalLeaseSection extends StatelessWidget {
  const RentalLeaseSection({
    super.key,
    required this.settings,
    required this.unit,
    required this.year,
    required this.now,
    required this.sharer,
  });

  final SettingsController settings;
  final RentalUnit unit;
  final int year;
  final DateTime now;
  final FileSharer sharer;

  RentalData get _data => settings.rental;

  Future<void> _edit(BuildContext pContext, RentalLease pLease, {bool pNew = false}) async {
    final vLease = await askLease(pContext, pLease);
    if (vLease == null) {
      return;
    }
    final vBase = pNew ? _data : _data.withoutLease(pLease);
    await settings.setRental(vBase.withLease(vLease));
  }

  Future<void> _revise(BuildContext pContext, RentalLease pLease) async {
    final vIrl = await askIrl(pContext, pLease);
    if (vIrl == null) {
      return;
    }
    await settings.setRental(
      _data.withLease(
        pLease.copyWith(rentCents: revisedRent(pLease.rentCents, pLease.irl, vIrl), irl: vIrl),
      ),
    );
  }

  Future<void> _receipt(BuildContext pContext, RentalLease pLease) async {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    var vLandlord = _data.landlord;
    if (vLandlord.isEmpty) {
      final vAsked = await askLandlord(pContext, vLandlord);
      if (vAsked == null) {
        return;
      }
      vLandlord = vAsked;
      await settings.setRental(_data.copyWith(landlord: vAsked));
    }
    if (!pContext.mounted) {
      return;
    }
    final vMonth = await askReceiptMonth(pContext, now);
    if (vMonth == null) {
      return;
    }
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vDate = DateFormat.yMMMMd(vLocale);
    final vPeriod = DateFormat.yMMMM(vLocale).format(vMonth);
    final vLines = [
      vTexts.receiptLandlord(vLandlord.name, vLandlord.address),
      vTexts.receiptTenant(pLease.tenant),
      vTexts.receiptHome(pLease.address.isEmpty ? unit.name : pLease.address),
      vTexts.receiptPeriod(
        vDate.format(vMonth),
        vDate.format(DateTime(vMonth.year, vMonth.month + 1, 0)),
      ),
      '',
      vTexts.receiptRent(money(pLease.rentCents)),
      vTexts.receiptCharges(money(pLease.chargesCents)),
      vTexts.receiptTotal(money(pLease.totalCents)),
      '',
      vTexts.receiptStatement(vLandlord.name, pLease.tenant, money(pLease.totalCents)),
      '',
      vTexts.receiptDone(vDate.format(now)),
    ];
    final vBytes = await buildTextPdf(vTexts.receiptTitle(vPeriod), vLines);
    await sharer.shareBytes(
      'quittance-${vMonth.year}-${vMonth.month.toString().padLeft(2, '0')}.pdf',
      vBytes,
      pMime: 'application/pdf',
    );
  }

  Future<void> _togglePayment(RentalLease pLease, DateTime pMonth, {required bool pPaid}) =>
      settings.setRental(
        _data.withPayment(
          RentPayment(
            unitId: pLease.unitId,
            month: pMonth,
            receivedOn: DateTime(now.year, now.month, now.day),
            rentCents: pLease.rentCents,
            chargesCents: pLease.chargesCents,
          ),
          pRemove: pPaid,
        ),
      );

  /// Lettre de relance, ou de mise en demeure pour plusieurs mois, en PDF.
  Future<void> _letter(
    BuildContext pContext,
    RentalLease pLease,
    List<DateTime> pLate, {
    required bool pFormal,
  }) async {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    var vLandlord = _data.landlord;
    if (vLandlord.isEmpty) {
      final vAsked = await askLandlord(pContext, vLandlord);
      if (vAsked == null) {
        return;
      }
      vLandlord = vAsked;
      await settings.setRental(_data.copyWith(landlord: vAsked));
    }
    final vMonthName = DateFormat.yMMMM(vLocale);
    final vMonths = pLate.map(vMonthName.format).join(', ');
    final vTotal = formatMoney(pLease.totalCents * pLate.length, pLanguage: vLanguage);
    final vLines = [
      '${vLandlord.name}, ${vLandlord.address}',
      vTexts.rentLetterTo(pLease.tenant, pLease.address.isEmpty ? unit.name : pLease.address),
      vTexts.rentLetterDate(DateFormat.yMMMMd(vLocale).format(now)),
      '',
      pFormal ? vTexts.rentLetterFormalSubject : vTexts.rentLetterReminderSubject,
      '',
      pFormal
          ? vTexts.rentLetterFormalBody(vMonths, vTotal)
          : vTexts.rentLetterReminderBody(vMonths, vTotal),
      '',
      vTexts.terminationBye,
      vLandlord.name,
      if (pFormal) ...['', vTexts.rentLetterFormalSend],
    ];
    final vBytes = await buildTextPdf(
      pFormal ? vTexts.rentLetterFormalSubject : vTexts.rentLetterReminderSubject,
      vLines,
    );
    await sharer.shareBytes(
      pFormal ? 'mise-en-demeure.pdf' : 'relance-loyer.pdf',
      vBytes,
      pMime: 'application/pdf',
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vDate = DateFormat.yMMMd(Localizations.localeOf(pContext).toString());
    final vTheme = Theme.of(pContext);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vLease =
        currentLease(_data.leases, unit.id, now) ??
        _data.leases.where((pLease) => pLease.unitId == unit.id).lastOrNull;
    if (vLease == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          key: Key('lease-add-${unit.id}'),
          onPressed: () => _edit(
            pContext,
            RentalLease(
              unitId: unit.id,
              tenant: '',
              start: DateTime(now.year, now.month),
              rentCents: 0,
            ),
            pNew: true,
          ),
          icon: const Icon(Icons.assignment_outlined),
          label: Text(vTexts.leaseAdd),
        ),
      );
    }
    final vRegul = vLease.chargesCents > 0 ? chargesRegularization(_data, vLease, year) : null;
    final vEnd = vLease.end;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          key: Key('lease-${unit.id}'),
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.assignment_ind_outlined),
          title: Text(vLease.tenant),
          subtitle: Text(
            vTexts.leaseSummary(
              money(vLease.rentCents),
              money(vLease.chargesCents),
              vDate.format(vLease.start),
            ),
          ),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () => _edit(pContext, vLease),
        ),
        if (vEnd == null && vLease.irl != null)
          Text(
            vTexts.leaseNextRevision(vDate.format(nextAnniversary(vLease, now))),
            key: Key('lease-revision-${unit.id}'),
          ),
        if (vRegul != null)
          Text(
            vRegul.balance >= 0
                ? vTexts.leaseRegulDue(
                    year,
                    money(vRegul.provisions),
                    money(vRegul.actual),
                    money(vRegul.balance),
                  )
                : vTexts.leaseRegulBack(
                    year,
                    money(vRegul.provisions),
                    money(vRegul.actual),
                    money(-vRegul.balance),
                  ),
            key: Key('lease-regul-${unit.id}'),
          ),
        if (vLease.depositCents > 0)
          Text(
            vEnd == null
                ? vTexts.leaseDepositHeld(money(vLease.depositCents))
                : vTexts.leaseDepositReturn(
                    money(vLease.depositCents),
                    vDate.format(depositDeadline(vLease, pConforming: true)!),
                    vDate.format(depositDeadline(vLease, pConforming: false)!),
                  ),
            key: Key('lease-deposit-${unit.id}'),
          ),
        _MonthsRow(
          lease: vLease,
          payments: _data.payments,
          year: year,
          now: now,
          onToggle: (pMonth, pPaid) => _togglePayment(vLease, pMonth, pPaid: pPaid),
        ),
        if (lateMonths(vLease, _data.payments, now) case final vLate when vLate.isNotEmpty) ...[
          Text(
            vTexts.leaseLate(vLate.length),
            key: Key('lease-late-${unit.id}'),
            style: TextStyle(color: vTheme.colorScheme.error),
          ),
          Wrap(
            spacing: 8,
            children: [
              TextButton.icon(
                key: Key('lease-reminder-${unit.id}'),
                onPressed: () => _letter(pContext, vLease, vLate, pFormal: false),
                icon: const Icon(Icons.mail_outline),
                label: Text(vTexts.leaseReminderLetter),
              ),
              TextButton.icon(
                key: Key('lease-formal-${unit.id}'),
                onPressed: () => _letter(pContext, vLease, vLate, pFormal: true),
                icon: const Icon(Icons.gavel),
                label: Text(vTexts.leaseFormalLetter),
              ),
            ],
          ),
        ],
        if (vEnd == null && insuranceDue(vLease, now))
          Text(
            vTexts.leaseInsuranceDue,
            key: Key('lease-insurance-${unit.id}'),
            style: TextStyle(color: vTheme.colorScheme.error),
          ),
        Wrap(
          spacing: 8,
          children: [
            if (vEnd == null)
              TextButton.icon(
                key: Key('lease-receipt-${unit.id}'),
                onPressed: () => _receipt(pContext, vLease),
                icon: const Icon(Icons.receipt_long_outlined),
                label: Text(vTexts.leaseReceipt),
              ),
            if (vEnd == null && vLease.irl != null)
              TextButton.icon(
                key: Key('lease-revise-${unit.id}'),
                onPressed: () => _revise(pContext, vLease),
                icon: const Icon(Icons.trending_up),
                label: Text(vTexts.leaseRevise),
              ),
            if (vEnd != null)
              TextButton.icon(
                key: Key('lease-new-${unit.id}'),
                onPressed: () => _edit(
                  pContext,
                  RentalLease(
                    unitId: unit.id,
                    tenant: '',
                    address: vLease.address,
                    start: DateTime(now.year, now.month),
                    rentCents: vLease.rentCents,
                    chargesCents: vLease.chargesCents,
                    depositCents: vLease.depositCents,
                    irl: vLease.irl,
                  ),
                  pNew: true,
                ),
                icon: const Icon(Icons.person_add_alt),
                label: Text(vTexts.leaseNew),
              ),
          ],
        ),
      ],
    );
  }
}

/// Les douze mois de l'année du bail : coché quand le loyer est reçu, en rouge quand il est en
/// retard ; un appui note ou efface le paiement.
class _MonthsRow extends StatelessWidget {
  const _MonthsRow({
    required this.lease,
    required this.payments,
    required this.year,
    required this.now,
    required this.onToggle,
  });

  final RentalLease lease;
  final List<RentPayment> payments;
  final int year;
  final DateTime now;
  final void Function(DateTime pMonth, bool pPaid) onToggle;

  @override
  Widget build(BuildContext pContext) {
    final vScheme = Theme.of(pContext).colorScheme;
    final vName = DateFormat.MMM(Localizations.localeOf(pContext).toString());

    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: [
        for (var vMonth = 1; vMonth <= 12; vMonth++)
          if (rentStatus(lease, payments, DateTime(year, vMonth), now) case final vStatus
              when vStatus != RentStatus.outside)
            FilterChip(
              key: Key('rent-${lease.unitId}-$year-$vMonth'),
              visualDensity: VisualDensity.compact,
              label: Text(vName.format(DateTime(year, vMonth))),
              selected: vStatus == RentStatus.paid,
              avatar: vStatus == RentStatus.late
                  ? Icon(Icons.priority_high, size: 16, color: vScheme.error)
                  : null,
              onSelected: (_) => onToggle(DateTime(year, vMonth), vStatus == RentStatus.paid),
            ),
      ],
    );
  }
}
