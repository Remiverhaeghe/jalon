import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/money.dart';
import '../logic/rent_receipt.dart';
import '../logic/rental_lease.dart';
import '../logic/text_pdf.dart';
import '../storage/file_sharer.dart';

/// Lignes d'une quittance : bailleur, locataire, logement, période, sommes reçues, date du
/// paiement, puis la déclaration du bailleur.
List<String> receiptLines(
  BuildContext pContext,
  Landlord pLandlord,
  RentalLease pLease,
  String pUnitName,
  RentReceipt pReceipt,
  DateTime pNow,
) {
  final vTexts = AppLocalizations.of(pContext);
  final vLocale = Localizations.localeOf(pContext);
  final vDate = DateFormat.yMMMMd(vLocale.toString());
  String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);

  return [
    vTexts.receiptLandlord(pLandlord.name, pLandlord.address),
    vTexts.receiptTenant(pLease.tenant),
    vTexts.receiptHome(pLease.address.isEmpty ? pUnitName : pLease.address),
    vTexts.receiptPeriod(vDate.format(pReceipt.from), vDate.format(pReceipt.to)),
    '',
    vTexts.receiptRent(money(pReceipt.rentCents)),
    vTexts.receiptCharges(money(pReceipt.chargesCents)),
    vTexts.receiptTotal(money(pReceipt.totalCents)),
    vTexts.receiptPaidOn(vDate.format(pReceipt.receivedOn)),
    '',
    vTexts.receiptStatement(pLandlord.name, pLease.tenant, money(pReceipt.totalCents)),
    '',
    vTexts.receiptDone(vDate.format(pNow)),
    pLandlord.name,
  ];
}

/// Partage la quittance d'un mois en PDF.
Future<void> shareReceipt(
  BuildContext pContext,
  FileSharer pSharer,
  Landlord pLandlord,
  RentalLease pLease,
  String pUnitName,
  RentReceipt pReceipt,
  DateTime pNow,
) async {
  final vTexts = AppLocalizations.of(pContext);
  final vPeriod = DateFormat.yMMMM(Localizations.localeOf(pContext).toString());
  final vLines = receiptLines(pContext, pLandlord, pLease, pUnitName, pReceipt, pNow);
  final vBytes = await buildTextPdf(vTexts.receiptTitle(vPeriod.format(pReceipt.month)), vLines);
  await pSharer.shareBytes(pReceipt.fileName, vBytes, pMime: 'application/pdf');
}

/// Partage les quittances de tous les mois payés de l'année en un PDF, une page par mois.
Future<void> shareYearReceipts(
  BuildContext pContext,
  FileSharer pSharer,
  Landlord pLandlord,
  RentalLease pLease,
  String pUnitName,
  List<RentReceipt> pReceipts,
  int pYear,
  DateTime pNow,
) async {
  final vTexts = AppLocalizations.of(pContext);
  final vPeriod = DateFormat.yMMMM(Localizations.localeOf(pContext).toString());
  final vLines = <String>[
    for (final (vIndex, vReceipt) in pReceipts.indexed) ...[
      if (vIndex > 0) pdfPageBreak,
      '# ${vTexts.receiptTitle(vPeriod.format(vReceipt.month))}',
      ...receiptLines(pContext, pLandlord, pLease, pUnitName, vReceipt, pNow),
    ],
  ];
  final vBytes = await buildTextPdf(vTexts.receiptsYearTitle(pYear), vLines);
  await pSharer.shareBytes('quittances-$pYear.pdf', vBytes, pMime: 'application/pdf');
}
