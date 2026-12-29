import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/item.dart';
import '../logic/loans.dart';
import '../logic/net_worth.dart';
import '../logic/money.dart';
import '../logic/profile_sheet.dart';
import '../logic/real_worth.dart';
import '../logic/text_pdf.dart';
import '../storage/file_sharer.dart';
import 'holdings_screen.dart' show placeLabel;
import 'paper_text.dart' show identityKindText;

/// Les lignes de la fiche : échéances à venir, puis contrats avec référence et contact.
List<String> profileSheetLines(
  AppLocalizations pTexts,
  ProfileSheet pSheet,
  String pDate,
  DateFormat pDay,
  String Function(int) pMoney,
) => [
  pTexts.emergencyDate(pDate),
  '',
  if (pSheet.events.isNotEmpty) '# ${pTexts.profileSheetUpcoming}',
  for (final vEvent in pSheet.events)
    '${pDay.format(vEvent.date)} · ${vEvent.item.name}'
        '${vEvent.item.amountCents != null ? ' · ${pMoney(vEvent.item.amountCents!)}' : ''}',
  if (pSheet.events.isNotEmpty) '',
  if (pSheet.identities.isNotEmpty) '# ${pTexts.profileSheetIdentities}',
  for (final vIdentity in pSheet.identities)
    '${identityKindText(pTexts, vIdentity.document.kind)} · ${vIdentity.folder} · '
        '${pTexts.profileSheetValidUntil(pDay.format(vIdentity.document.expires!))}',
  if (pSheet.identities.isNotEmpty) '',
  if (pSheet.contracts.isNotEmpty) '# ${pTexts.emergencyContracts}',
  for (final vItem in pSheet.contracts) ...[
    vItem.name,
    if (vItem.reference.isNotEmpty) '  ${pTexts.emergencyReference} : ${vItem.reference}',
    if (vItem.contact.isNotEmpty) '  ${pTexts.emergencyContact} : ${vItem.contact}',
  ],
];

/// La section « Argent » de la fiche : où se trouve l'argent (lieu, compte, montant) et les crédits
/// en cours, pour qu'un proche sache où chercher. Vide sans compte ni crédit.
List<String> wealthSheetLines(
  AppLocalizations pTexts,
  List<Holding> pHoldings,
  List<Loan> pLoans,
  DateTime pNow,
  String Function(int) pMoney, {
  List<HoldingCosts> pCosts = const [],
}) {
  final vOpenLoans = [
    for (final vLoan in pLoans)
      if (loanState(vLoan, pNow).paymentsLeft > 0) vLoan,
  ];

  return [
    if (pHoldings.isNotEmpty) ...[
      '',
      '# ${pTexts.holdingsWhere}',
      for (final vOne in pHoldings)
        [
          vOne.name,
          placeLabel(pTexts, placeOf(vOne)),
          pMoney(vOne.cents),
          ..._costParts(pTexts, vOne, pCosts, pNow, pMoney),
        ].join(' · '),
    ],
    if (vOpenLoans.isNotEmpty) ...[
      '',
      '# ${pTexts.loansTitle}',
      for (final vLoan in vOpenLoans)
        '${vLoan.name} · ${pTexts.loansFreed(pMoney(vLoan.paymentCents))}',
    ],
  ];
}

/// Ce que la fiche ajoute à un placement quand ses coûts sont connus : l'organisme, les frais de
/// gestion par an et ce qu'il reste après l'impôt d'un retrait.
List<String> _costParts(
  AppLocalizations pTexts,
  Holding pHolding,
  List<HoldingCosts> pCosts,
  DateTime pNow,
  String Function(int) pMoney,
) {
  final vOwn = pCosts.where((pOne) => pOne.holdingId == pHolding.id).firstOrNull;
  if (vOwn == null) {
    return const [];
  }
  final vWorth = realWorth(pHolding, vOwn, pHolding.openedOn, pNow);
  final vFees = yearlyFeeCents(pHolding, vOwn);

  return [
    if (vOwn.organization.isNotEmpty) vOwn.organization,
    if (vFees > 0) pTexts.realWorthFees(pMoney(vFees)),
    if (vWorth.known) pTexts.sheetNetAfterTax(pMoney(vWorth.netCents)),
  ];
}

/// Écrit la fiche du profil [pName] en PDF et la partage ; faux quand il n'y a rien à y mettre.
Future<bool> shareProfileSheet(
  BuildContext pContext, {
  required Iterable<JalonItem> pItems,
  required String pName,
  required DateTime pNow,
  required FileSharer pSharer,
  Iterable<SheetIdentity> pIdentities = const [],
  List<Holding> pHoldings = const [],
  List<Loan> pLoans = const [],
  List<HoldingCosts> pCosts = const [],
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vLocale = Localizations.localeOf(pContext);
  final vSheet = buildProfileSheet(pItems, pNow, pIdentities: pIdentities);
  if (vSheet.isEmpty && pHoldings.isEmpty && pLoans.isEmpty) {
    return false;
  }
  String money(int pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode);
  final vLines = [
    ...profileSheetLines(
      vTexts,
      vSheet,
      DateFormat.yMd(vLocale.toString()).format(pNow),
      DateFormat.yMd(vLocale.toString()),
      money,
    ),
    ...wealthSheetLines(vTexts, pHoldings, pLoans, pNow, money, pCosts: pCosts),
  ];
  final vBytes = await buildTextPdf(vTexts.profileSheetTitle(pName), vLines);
  await pSharer.shareBytes('jalon-fiche.pdf', vBytes, pMime: 'application/pdf');

  return true;
}
