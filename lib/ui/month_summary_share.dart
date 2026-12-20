import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/agenda.dart';
import '../logic/money.dart';
import '../logic/month_summary.dart';
import '../logic/text_pdf.dart';
import '../storage/file_sharer.dart';

/// Écrit le résumé du mois de [pNow] en PDF et le partage ; renvoie faux quand le mois n'a aucune
/// échéance.
Future<bool> shareMonthSummary(
  BuildContext pContext, {
  required Iterable<DueEvent> pEvents,
  required DateTime pNow,
  required FileSharer pSharer,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vLocale = Localizations.localeOf(pContext);
  final vSummary = monthSummary(pEvents, pNow);
  if (vSummary.isEmpty) {
    return false;
  }
  final vDay = DateFormat.MMMEd(vLocale.toString());
  final vTitle = vTexts.monthSummaryTitle(DateFormat.yMMMM(vLocale.toString()).format(pNow));
  final vLines = [
    vTexts.monthSummaryCount(vSummary.events.length),
    if (vSummary.paymentsCents > 0)
      vTexts.monthSummaryPayments(
        formatMoney(vSummary.paymentsCents, pLanguage: vLocale.languageCode),
      ),
    '',
    for (final vEvent in vSummary.events)
      '${vDay.format(vEvent.date)} : ${vEvent.item.name}'
          '${vEvent.kind == DueKind.renewal && vEvent.item.amountCents != null ? ' (${formatMoney(vEvent.item.amountCents!, pLanguage: vLocale.languageCode)})' : ''}',
  ];
  final vBytes = await buildTextPdf(vTitle, vLines);
  await pSharer.shareBytes(
    'jalon-mois-${pNow.year}-${pNow.month.toString().padLeft(2, '0')}.pdf',
    vBytes,
    pMime: 'application/pdf',
  );

  return true;
}
