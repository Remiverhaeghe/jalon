import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import '../logic/text_pdf.dart';
import '../logic/year_review.dart';
import '../storage/file_sharer.dart';

/// Les lignes du bilan : abonnements, entretien par groupe, puis prix qui ont bougé.
List<String> yearReviewLines(
  AppLocalizations pTexts,
  YearReview pReview,
  String Function(int) pMoney,
  DateFormat pFormat,
) => [
  '# ${pTexts.yearReviewSubscriptions}',
  pTexts.yearReviewSubscriptionsLine(pMoney(pReview.subscriptionsYearlyCents)),
  '',
  '# ${pTexts.yearReviewUpkeep}',
  pTexts.yearReviewUpkeepLine(pReview.doneCount, pMoney(pReview.upkeepSpentCents)),
  for (final vGroup in pReview.upkeepByGroup.entries)
    '  ${vGroup.key.isEmpty ? pTexts.yearReviewNoGroup : vGroup.key} : ${pMoney(vGroup.value)}',
  if (pReview.priceChanges.isNotEmpty) ...[
    '',
    '# ${pTexts.yearReviewPrices}',
    for (final vChange in pReview.priceChanges)
      '${pFormat.format(vChange.date)} ${vChange.name} : '
          '${vChange.deltaCents > 0 ? '+' : ''}${pMoney(vChange.deltaCents)}',
  ],
];

/// Écrit le bilan de l'année [pYear] en PDF et le partage ; renvoie faux quand il n'y a rien à y
/// mettre.
Future<bool> shareYearReview(
  BuildContext pContext, {
  required Iterable<JalonItem> pItems,
  required int pYear,
  required DateTime pNow,
  required FileSharer pSharer,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  final vReview = buildYearReview(pItems, pYear, pNow);
  if (vReview.isEmpty) {
    return false;
  }
  final vLines = yearReviewLines(
    vTexts,
    vReview,
    (pCents) => formatMoney(pCents, pLanguage: vLanguage),
    DateFormat.yMd(vLanguage),
  );
  final vBytes = await buildTextPdf(vTexts.yearReviewTitle(pYear), vLines);
  await pSharer.shareBytes('jalon-bilan-$pYear.pdf', vBytes, pMime: 'application/pdf');

  return true;
}
