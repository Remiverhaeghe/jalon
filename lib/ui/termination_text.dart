import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';

/// Texte d'une résiliation : l'objet (pour un mail) et le corps.
class TerminationText {
  const TerminationText({required this.subject, required this.body});

  final String subject;
  final String body;
}

/// Compose la lettre ou le mail de résiliation. Les blancs (nom, adresse, référence, ville) sont
/// simplement omis ; sans [pEffective], la résiliation prend effet à la première date possible.
/// Une lettre porte le nom, l'adresse et le lieu en en-tête et en pied ; un mail ne garde que la
/// signature.
TerminationText buildTermination(
  AppLocalizations pTexts, {
  required String pLanguage,
  required String pService,
  required DateTime pToday,
  required bool pAsMail,
  String pName = '',
  String pAddress = '',
  String pRef = '',
  String pCity = '',
  DateTime? pEffective,
}) {
  final vDay = DateFormat.yMMMMd(pLanguage);
  final vName = pName.trim();
  final vAddress = pAddress.trim();
  final vRef = pRef.trim();
  final vCity = pCity.trim();
  final vPlace = vCity.isEmpty
      ? pTexts.terminationDateOnly(vDay.format(pToday))
      : pTexts.terminationPlaceDate(vCity, vDay.format(pToday));
  final vLines = <String>[
    if (!pAsMail && vName.isNotEmpty) vName,
    if (!pAsMail && vAddress.isNotEmpty) vAddress,
    if (!pAsMail && (vName.isNotEmpty || vAddress.isNotEmpty)) '',
    if (!pAsMail) vPlace,
    if (!pAsMail) '',
    pAsMail ? pTexts.mailHello : pTexts.terminationHello,
    '',
    pTexts.terminationAsk(pService),
    if (vRef.isNotEmpty) pTexts.terminationRefLine(vRef),
    pEffective == null
        ? pTexts.terminationWhenSoon
        : pTexts.terminationWhenDate(vDay.format(pEffective)),
    '',
    pTexts.terminationConfirm,
    '',
    pTexts.letterAvailable,
    '',
    pAsMail ? pTexts.mailBye : pTexts.terminationBye,
    if (vName.isNotEmpty) vName,
    if (pAsMail && vAddress.isNotEmpty) vAddress,
  ];

  return TerminationText(subject: pTexts.terminationSubject(pService), body: vLines.join('\n'));
}
