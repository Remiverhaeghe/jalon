import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import '../logic/profile_sheet.dart';
import '../logic/text_pdf.dart';
import '../storage/file_sharer.dart';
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

/// Écrit la fiche du profil [pName] en PDF et la partage ; faux quand il n'y a rien à y mettre.
Future<bool> shareProfileSheet(
  BuildContext pContext, {
  required Iterable<JalonItem> pItems,
  required String pName,
  required DateTime pNow,
  required FileSharer pSharer,
  Iterable<SheetIdentity> pIdentities = const [],
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vLocale = Localizations.localeOf(pContext);
  final vSheet = buildProfileSheet(pItems, pNow, pIdentities: pIdentities);
  if (vSheet.isEmpty) {
    return false;
  }
  final vLines = profileSheetLines(
    vTexts,
    vSheet,
    DateFormat.yMd(vLocale.toString()).format(pNow),
    DateFormat.yMd(vLocale.toString()),
    (pCents) => formatMoney(pCents, pLanguage: vLocale.languageCode),
  );
  final vBytes = await buildTextPdf(vTexts.profileSheetTitle(pName), vLines);
  await pSharer.shareBytes('jalon-fiche.pdf', vBytes, pMime: 'application/pdf');

  return true;
}
