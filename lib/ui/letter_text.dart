import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import 'termination_text.dart';

/// Courriers types autres que la résiliation.
enum LetterKind { dispute, fees, address, followUp }

/// Compose un courrier type (lettre ou mail) : en-tête de lettre, demande, formule de fin. Les
/// blancs sont omis ; [pDetail] est l'objet de la demande (le prélèvement, les frais, la nouvelle
/// adresse) et [pDate] la date qui s'y rattache, facultative.
TerminationText buildLetter(
  AppLocalizations pTexts, {
  required LetterKind pKind,
  required String pLanguage,
  required DateTime pToday,
  required bool pAsMail,
  required String pDetail,
  String pName = '',
  String pAddress = '',
  String pRef = '',
  String pCity = '',
  DateTime? pDate,
}) {
  final vDay = DateFormat.yMMMMd(pLanguage);
  final vName = pName.trim();
  final vAddress = pAddress.trim();
  final vRef = pRef.trim();
  final vCity = pCity.trim();
  final vDetail = pDetail.trim();
  final vDate = pDate == null ? null : vDay.format(pDate);
  final vPlace = vCity.isEmpty
      ? pTexts.terminationDateOnly(vDay.format(pToday))
      : pTexts.terminationPlaceDate(vCity, vDay.format(pToday));
  final (String vSubject, String vAsk, String vWant) = switch (pKind) {
    LetterKind.dispute => (
      pTexts.letterSubjectDispute,
      vDate == null
          ? pTexts.letterAskDispute(vDetail)
          : pTexts.letterAskDisputeDate(vDetail, vDate),
      pTexts.letterWantDispute,
    ),
    LetterKind.fees => (
      pTexts.letterSubjectFees,
      vDate == null ? pTexts.letterAskFees(vDetail) : pTexts.letterAskFeesDate(vDetail, vDate),
      pTexts.letterWantFees,
    ),
    LetterKind.address => (
      pTexts.letterSubjectAddress,
      vDate == null
          ? pTexts.letterAskAddress(vDetail)
          : pTexts.letterAskAddressDate(vDate, vDetail),
      pTexts.letterWantAddress,
    ),
    LetterKind.followUp => (
      pTexts.letterSubjectFollowUp,
      vDate == null
          ? pTexts.letterAskFollowUp(vDetail)
          : pTexts.letterAskFollowUpDate(vDetail, vDate),
      pTexts.letterWantFollowUp,
    ),
  };
  final vLines = <String>[
    if (!pAsMail && vName.isNotEmpty) vName,
    if (!pAsMail && vAddress.isNotEmpty) vAddress,
    if (!pAsMail && (vName.isNotEmpty || vAddress.isNotEmpty)) '',
    if (!pAsMail) vPlace,
    if (!pAsMail) '',
    pAsMail ? pTexts.mailHello : pTexts.terminationHello,
    '',
    vAsk,
    if (vRef.isNotEmpty) pTexts.terminationRefLine(vRef),
    vWant,
    '',
    pTexts.letterAvailable,
    '',
    pAsMail ? pTexts.mailBye : pTexts.terminationBye,
    if (vName.isNotEmpty) vName,
    if (pAsMail && vAddress.isNotEmpty) vAddress,
  ];

  return TerminationText(subject: vSubject, body: vLines.join('\n'));
}
