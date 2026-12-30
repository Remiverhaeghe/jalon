import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/job_offers.dart';
import '../logic/money.dart';
import '../logic/offer_compare.dart';
import '../logic/paper_tree.dart';
import '../logic/text_pdf.dart';
import '../storage/file_sharer.dart';

/// Les lignes de la fiche d'une offre : ses chiffres, puis l'écart avec aujourd'hui.
List<String> offerSheetLines(
  AppLocalizations pTexts,
  JobOffer pOffer,
  OfferComparison? pResult,
  String Function(int) pMoney,
) {
  String signed(int pCents) => '${pCents >= 0 ? '+' : '−'}${pMoney(pCents.abs())}';

  return [
    '${pTexts.offerAnnual} : ${pMoney(pOffer.annualCents)} · ${pTexts.offerMonths(pOffer.months)}'
        ' · ${pOffer.percent} %',
    if (pResult != null) ...[
      '${pTexts.jobGross} : ${pMoney(pResult.monthlyGrossCents)}',
      '${pTexts.offerFullTime} : ${pMoney(pResult.fullTimeMonthlyCents)}',
      if (pResult.monthlyNetCents != null)
        '${pTexts.simNet} : ${pMoney(pResult.monthlyNetCents!)}',
      '${pTexts.offerVsNow} : ${signed(pResult.diffCents)}',
      if (pResult.totalDiffCents != null)
        '${pTexts.offerTotal} : ${signed(pResult.totalDiffCents!)}',
    ],
    if (pOffer.benefitsCents > 0) '${pTexts.offerBenefits} : ${pMoney(pOffer.benefitsCents)}',
    if (pOffer.leaveDays != null) '${pTexts.offerLeave} : ${pOffer.leaveDays}',
    '',
    pTexts.offerNote,
  ];
}

/// Écrit la fiche de [pOffer] en PDF d'une page et la partage.
Future<void> shareOffer(
  BuildContext pContext, {
  required JobOffer pOffer,
  required OfferComparison? pResult,
  required FileSharer pSharer,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  final vLines = offerSheetLines(
    vTexts,
    pOffer,
    pResult,
    (pCents) => formatMoney(pCents, pLanguage: vLanguage),
  );
  final vBytes = await buildTextPdf(pOffer.name, vLines);
  final vName = safeFileName(pOffer.name);
  await pSharer.shareBytes(
    'jalon-offre-${vName.isEmpty ? 'offre' : vName}.pdf',
    vBytes,
    pMime: 'application/pdf',
  );
}
