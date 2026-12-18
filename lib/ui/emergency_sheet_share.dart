import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/emergency_sheet.dart';
import '../logic/item.dart';
import '../logic/people.dart';
import '../logic/text_pdf.dart';
import '../storage/file_sharer.dart';
import 'people_screen.dart';

/// Les lignes de la fiche d'urgence : proches à joindre, puis contrats avec leur référence.
List<String> emergencySheetLines(AppLocalizations pTexts, EmergencySheet pSheet, String pDate) => [
  pTexts.emergencyDate(pDate),
  '',
  if (pSheet.people.isNotEmpty) '# ${pTexts.emergencyPeople}',
  for (final vPerson in pSheet.people) ...[
    '${vPerson.displayName} (${personRoleLabel(pTexts, vPerson.role)})',
    for (final vValue in [vPerson.mobile, vPerson.phone, vPerson.email])
      if (vValue.isNotEmpty) '  $vValue',
  ],
  if (pSheet.people.isNotEmpty) '',
  if (pSheet.contracts.isNotEmpty) '# ${pTexts.emergencyContracts}',
  for (final vItem in pSheet.contracts) ...[
    vItem.name,
    if (vItem.reference.isNotEmpty) '  ${pTexts.emergencyReference} : ${vItem.reference}',
    if (vItem.contact.isNotEmpty) '  ${pTexts.emergencyContact} : ${vItem.contact}',
  ],
];

/// Écrit la fiche d'urgence en PDF et la partage ; renvoie faux quand il n'y a rien à y mettre.
Future<bool> shareEmergencySheet(
  BuildContext pContext, {
  required Iterable<JalonItem> pItems,
  required List<Person> pPeople,
  required DateTime pNow,
  required FileSharer pSharer,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vLanguage = Localizations.localeOf(pContext).languageCode;
  final vSheet = buildEmergencySheet(pItems, pPeople);
  if (vSheet.isEmpty) {
    return false;
  }
  final vLines = emergencySheetLines(vTexts, vSheet, DateFormat.yMd(vLanguage).format(pNow));
  final vBytes = await buildTextPdf(vTexts.emergencyTitle, vLines);
  await pSharer.shareBytes('jalon-urgence.pdf', vBytes, pMime: 'application/pdf');

  return true;
}
