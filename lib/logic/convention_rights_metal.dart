/// Les droits d'un poste de la Métallurgie (convention collective nationale du 7 février 2022,
/// IDCC 3248, appliquée depuis le 1er janvier 2024) : seulement ce qui est relevé dans son texte.
/// Un droit dont la valeur dépend d'un détail non relevé ici (âge, groupe) n'a pas de valeur : les
/// boutons mènent à la convention, qui fait foi.
///
/// Articles : essai 70.3, congés payés 83 et 89, événements de famille 90, maladie 91, maternité
/// 92.1, préavis de licenciement 75.2.1, indemnité de licenciement 75.3.1. Le classement se fait en
/// groupes A à I : A à E hors cadres, F à I cadres.
library;

import 'convention_rights.dart';

/// Vrai quand [pConvention] (telle qu'écrite sur le bulletin) est la convention de la Métallurgie.
bool isMetallurgy(String? pConvention) {
  if (pConvention == null) {
    return false;
  }
  final vText = pConvention.toLowerCase().replaceAll('é', 'e');

  return vText.contains('metallurgie') ||
      vText.contains('uimm') ||
      RegExp(r'\b3248\b').hasMatch(vText);
}

final _groupLetter = RegExp(r'^\s*([A-Ia-i])\s*$');
final _groupWord = RegExp(r'groupe\s*([A-Ia-i])\b', caseSensitive: false);

/// Le groupe de classification (A à I) lu sur le bulletin : une lettre seule dans le coefficient ou
/// « Groupe D » dans le coefficient ou l'emploi ; null sinon.
String? metallurgyGroup(String? pCoefficient, String? pPosition) {
  final vAlone = pCoefficient == null ? null : _groupLetter.firstMatch(pCoefficient);
  if (vAlone != null) {
    return vAlone.group(1)!.toUpperCase();
  }
  for (final vText in [pCoefficient, pPosition]) {
    final vWord = vText == null ? null : _groupWord.firstMatch(vText);
    if (vWord != null) {
      return vWord.group(1)!.toUpperCase();
    }
  }

  return null;
}

final _metalText = Uri.parse('https://code.travail.gouv.fr/convention-collective/3248-metallurgie');
Uri _law(String pArticle) => Uri.parse('https://code.travail.gouv.fr/code-du-travail/$pArticle');

/// Les mois d'essai en CDI, renouvellement exclu (article 70.3) : 2 pour les groupes A à C, 3 pour
/// D et E, 4 pour les cadres F à I.
int metallurgyTrialMonths(String pGroup) => switch (pGroup) {
  'A' || 'B' || 'C' => 2,
  'D' || 'E' => 3,
  _ => 4,
};

/// Les jours d'indemnisation à 100 % en maladie d'un groupe A à E : 90 de 1 à 5 ans, 120 de 5 à
/// 10 ans, 150 de 10 à 15 ans, 180 au-delà ; 0 sous un an.
int metallurgySickDays(int pSeniorityMonths) {
  if (pSeniorityMonths < 12) {
    return 0;
  }
  if (pSeniorityMonths < 60) {
    return 90;
  }
  if (pSeniorityMonths < 120) {
    return 120;
  }

  return pSeniorityMonths < 180 ? 150 : 180;
}

/// Le préavis de licenciement (article 75.2.1) : 1 mois avant 2 ans, 2 mois ensuite, et 3 mois dès
/// 3 ans pour le groupe E. Pour un cadre (F à I), dès 3 ans il vaut 3 mois au moins : 4 ou 6 mois
/// selon l'âge, ce que l'appli ne connaît pas (le second terme est alors vrai).
(int, bool) metallurgyNotice(String pGroup, int pSeniorityMonths) {
  if (pGroup.compareTo('E') > 0) {
    if (pSeniorityMonths >= 36) {
      return (3, true);
    }

    return (pSeniorityMonths >= 24 ? 2 : 1, false);
  }
  if (pGroup == 'E' && pSeniorityMonths >= 36) {
    return (3, false);
  }

  return (pSeniorityMonths >= 24 ? 2 : 1, false);
}

/// Les droits du groupe [pGroup] (A à I) après [pSeniorityMonths] mois d'ancienneté.
List<ConventionRight> metallurgyRights(String pGroup, int? pSeniorityMonths) {
  final vMonths = pSeniorityMonths ?? 0;
  final vManager = pGroup.compareTo('E') > 0;
  final vTrial = metallurgyTrialMonths(pGroup);
  final vNotice = pSeniorityMonths == null ? null : metallurgyNotice(pGroup, vMonths);

  ConventionRight family(RightKey pKey, [RightValue? pValue]) => ConventionRight(
    key: pKey,
    group: RightGroup.family,
    convention: pValue,
    verdict: RightVerdict.lawLink,
    conventionUrl: _metalText,
    lawUrl: _law('l3142-1'),
  );

  return [
    ConventionRight(
      key: RightKey.paidLeave,
      group: RightGroup.leave,
      convention: const RightValue(RightUnit.days, 30, 0, DayKind.workable),
      law: const RightValue(RightUnit.days, 30, 0, DayKind.workable),
      verdict: RightVerdict.same,
      conventionUrl: _metalText,
      lawUrl: _law('l3141-3'),
    ),
    ConventionRight(
      key: RightKey.seniorityLeave,
      group: RightGroup.leave,
      verdict: RightVerdict.lawNothing,
      conventionUrl: _metalText,
    ),
    family(RightKey.marriage, const RightValue(RightUnit.days, 7)),
    family(RightKey.birth, const RightValue(RightUnit.days, 3)),
    family(RightKey.mourningSpouse),
    family(RightKey.mourningParent, const RightValue(RightUnit.days, 3)),
    ConventionRight(
      key: RightKey.sickPay,
      group: RightGroup.health,
      convention: vManager ? null : RightValue(RightUnit.days, metallurgySickDays(vMonths)),
      law: const RightValue(RightUnit.days, 30, 30),
      verdict: vManager ? RightVerdict.lawLink : RightVerdict.better,
      conventionUrl: _metalText,
      lawUrl: _law('l1226-1'),
    ),
    ConventionRight(
      key: RightKey.maternity,
      group: RightGroup.health,
      convention: const RightValue(RightUnit.percent, 100),
      law: const RightValue.none(),
      verdict: RightVerdict.better,
      conventionUrl: _metalText,
      lawUrl: _law('l1225-17'),
    ),
    ConventionRight(
      key: RightKey.trialPeriod,
      group: RightGroup.leaving,
      convention: RightValue(RightUnit.months, vTrial),
      verdict: RightVerdict.lawLink,
      conventionUrl: _metalText,
      lawUrl: _law('l1221-19'),
    ),
    ConventionRight(
      key: RightKey.notice,
      group: RightGroup.leaving,
      convention: vNotice == null
          ? null
          : RightValue(RightUnit.months, vNotice.$1, vNotice.$2 ? 1 : 0),
      verdict: RightVerdict.lawLink,
      conventionUrl: _metalText,
      lawUrl: _law('l1234-1'),
    ),
    ConventionRight(
      key: RightKey.dismissalPay,
      group: RightGroup.leaving,
      convention: vManager ? null : const RightValue(RightUnit.none),
      law: const RightValue.none(),
      verdict: vManager ? RightVerdict.lawLink : RightVerdict.same,
      conventionUrl: _metalText,
      lawUrl: Uri.parse('https://www.service-public.gouv.fr/particuliers/vosdroits/F987'),
    ),
  ];
}
