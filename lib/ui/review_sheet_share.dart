import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/career.dart';
import '../logic/grid_catchup.dart';
import '../logic/job_overview.dart';
import '../logic/money.dart';
import '../logic/text_pdf.dart';
import '../state/papers_controller.dart';
import '../state/review_pack.dart';
import '../storage/file_sharer.dart';

/// Les lignes de la fiche d'entretien annuel : ce que les bulletins établissent, rien d'autre.
List<String> reviewSheetLines(
  AppLocalizations pTexts, {
  required JobOverview? pOverview,
  required CareerStatus pCareer,
  required GridCatchUp? pGrid,
  required DateTime pNow,
  required String Function(int) pMoney,
}) {
  String percent(int pPermille) {
    final vNumber = (pPermille.abs() / 10).toStringAsFixed(1).replaceAll('.', ',');

    return '${pPermille >= 0 ? '+' : '−'}$vNumber %';
  }

  String days(int pCenti) => (pCenti / 100).toStringAsFixed(2).replaceAll('.', ',');
  final vGross = pOverview?.grossCents;
  final vFull = pOverview?.fullTimeGrossCents;
  final vChange = pOverview?.grossChangePermille;
  final vAgo = pCareer.monthsSinceRaise(pNow);
  final vSeniority = pCareer.seniorityMonths;
  final vLevel = pCareer.level;

  return [
    if (vGross != null) '${pTexts.jobGross} : ${pMoney(vGross)} · ${pOverview!.activityPercent} %',
    if (vFull != null) '${pTexts.offerFullTime} : ${pMoney(vFull)}',
    if (pOverview?.netCents != null) '${pTexts.simNet} : ${pMoney(pOverview!.netCents!)}',
    if (vChange != null) '${pTexts.reviewYearChange} : ${percent(vChange)}',
    if ((pOverview?.bonusYearCents ?? 0) > 0)
      '${pTexts.yearIncomeBonus} : ${pMoney(pOverview!.bonusYearCents)}',
    if (vLevel != null) '${pTexts.reviewLevel} : ${vLevel.coefficient} (${vLevel.position})',
    if (vAgo != null) '${pTexts.careerLastRaise} : ${pTexts.careerMonthsAgo(vAgo)}',
    '${pTexts.careerRaises} : ${pCareer.raisesLastTwoYears}',
    if (vSeniority != null) '${pTexts.careerSeniority} : ${pTexts.careerYears(vSeniority ~/ 12)}',
    if (pOverview?.leaveCurCenti != null)
      '${pTexts.reviewLeaveCur} : ${days(pOverview!.leaveCurCenti!)}',
    if (pOverview?.leavePrevCenti != null)
      '${pTexts.reviewLeavePrev} : ${days(pOverview!.leavePrevCenti!)}',
    if (pGrid != null)
      '${pTexts.reviewGrid} : ${percent(pGrid.gridRisePermille)} · '
          '${percent(pGrid.salaryRisePermille)}',
    '',
    pTexts.reviewNotes,
  ];
}

/// Écrit la fiche d'entretien en PDF d'une page et la partage.
Future<void> shareReviewSheet(
  BuildContext pContext, {
  required JobOverview? pOverview,
  required CareerStatus pCareer,
  required GridCatchUp? pGrid,
  required DateTime pNow,
  required FileSharer pSharer,
  PapersController? pPapers,
  String pOwnerId = '',
}) async {
  final vMessenger = ScaffoldMessenger.of(pContext);
  final vTexts = AppLocalizations.of(pContext);
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  final vLines = reviewSheetLines(
    vTexts,
    pOverview: pOverview,
    pCareer: pCareer,
    pGrid: pGrid,
    pNow: pNow,
    pMoney: (pCents) => formatMoney(pCents, pLanguage: vLanguage),
  );
  final vBytes = await buildTextPdf(vTexts.reviewTitle(pNow.year), vLines);
  if (pPapers != null) {
    final vFiled = await fileReviewPack(
      pPapers: pPapers,
      pOwnerId: pOwnerId,
      pYear: pNow.year,
      pFolderName: vTexts.reviewFolderName(pNow.year),
      pSheet: vBytes,
      pNow: pNow,
    );
    if (vFiled > 0) {
      vMessenger.showSnackBar(SnackBar(content: Text(vTexts.reviewPackFiled(vFiled))));
    }
  }
  await pSharer.shareBytes('jalon-entretien-${pNow.year}.pdf', vBytes, pMime: 'application/pdf');
}
