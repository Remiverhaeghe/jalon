/// Les droits d'un poste Syntec, mis en regard du Code du travail : durée d'essai, préavis, congés,
/// primes, maladie, maternité, indemnité de licenciement. Chaque droit dit ce que prévoit la
/// convention pour ce poste (ETAM ou cadre, coefficient, ancienneté), ce que prévoit la loi quand
/// c'est connu, et d'où cela vient, pour y aller voir. Rien ne s'invente : ce qui n'existe ni dans
/// la convention ni dans la loi est dit tel quel, et une valeur de la loi non relevée ici renvoie
/// simplement à son article.
///
/// Sources : convention collective nationale du 15 décembre 1987 (IDCC 1486, texte à jour de
/// l'avenant n° 46) sur Légifrance, Code du travail sur code.travail.gouv.fr. Les chiffres de la
/// convention sont ceux relevés fin 2026 : à reprendre à chaque avenant.
library;

import 'convention_minimum.dart';

/// Pour qui on regarde : ETAM ou cadre, coefficient et ancienneté.
class RightsProfile {
  const RightsProfile({required this.isManager, this.coefficient, this.seniorityMonths});

  final bool isManager;
  final int? coefficient;
  final int? seniorityMonths;

  int? get seniorityYears => seniorityMonths == null ? null : seniorityMonths! ~/ 12;
}

enum RightGroup { pay, leave, family, health, leaving, time }

enum RightKey {
  vacationBonus,
  extraBonus,
  paidLeave,
  seniorityLeave,
  marriage,
  birth,
  mourningSpouse,
  mourningParent,
  mourningChild,
  sickChild,
  sickPay,
  maternity,
  trialPeriod,
  notice,
  jobSearch,
  dismissalPay,
  daysPackage,
  sundayWork,
}

/// Ce que la convention apporte de plus (ou pas) que la loi.
enum RightVerdict {
  /// La convention donne plus que la loi.
  better,

  /// Autant que la loi.
  same,

  /// Rien dans la loi : le droit vient de la convention seule.
  lawNothing,

  /// La valeur de la loi n'est pas relevée ici : un lien mène à son article.
  lawLink,
}

enum RightUnit { days, months, percent, none }

/// Jours ouvrés (du lundi au vendredi) ou ouvrables (du lundi au samedi).
enum DayKind { working, workable }

class RightValue {
  const RightValue(this.unit, [this.amount = 0, this.extra = 0, this.dayKind]);

  const RightValue.none() : this(RightUnit.none);

  final RightUnit unit;
  final int amount;

  /// Selon le droit : jours à 80 % (maladie), plancher de la hausse (dimanche), jours d'un enfant
  /// de moins d'un an (enfant malade), 1 pour un cadre (indemnité de licenciement).
  final int extra;
  final DayKind? dayKind;
}

class ConventionRight {
  const ConventionRight({
    required this.key,
    required this.group,
    this.convention,
    required this.verdict,
    required this.conventionUrl,
    this.law,
    this.lawUrl,
  });

  final RightKey key;
  final RightGroup group;

  /// Null quand la valeur de la convention n'est pas relevée ici : les boutons mènent à son texte.
  final RightValue? convention;
  final RightValue? law;
  final RightVerdict verdict;
  final Uri conventionUrl;
  final Uri? lawUrl;
}

final _conventionText = Uri.parse(
  'https://www.legifrance.gouv.fr/conv_coll/id/KALICONT000005635173',
);
final _familyArticle = Uri.parse(
  'https://legifrance.gouv.fr/conv_coll/id/KALIARTI000047513860/?idConteneur=KALICONT000005635173',
);
final _sickPage = Uri.parse(
  'https://code.travail.gouv.fr/contribution/1486-en-cas-darret-maladie-du-salarie-lemployeur-doit-il-assurer-le-maintien-de-salaire',
);

Uri _law(String pArticle) => Uri.parse('https://code.travail.gouv.fr/code-du-travail/$pArticle');

/// Les sites où mènent les liens : les textes officiels, rien d'autre.
bool isSourceUri(Uri pUri) =>
    pUri.scheme == 'https' &&
    const {
      'legifrance.gouv.fr',
      'www.legifrance.gouv.fr',
      'code.travail.gouv.fr',
      'service-public.gouv.fr',
      'www.service-public.gouv.fr',
      'info-retraite.fr',
      'www.info-retraite.fr',
    }.contains(pUri.host);

/// La période d'essai de la convention : 2 mois (ETAM 240 et 250), 3 mois (autres ETAM), 4 mois (cadres).
int syntecTrialMonths(RightsProfile pProfile) =>
    pProfile.isManager ? 4 : ((pProfile.coefficient ?? 275) <= 250 ? 2 : 3);

/// Le préavis de la convention : 3 mois pour un cadre ; pour un ETAM, 2 mois dès 2 ans d'ancienneté
/// ou à partir du coefficient 400, sinon 1 mois.
int syntecNoticeMonths(RightsProfile pProfile) {
  if (pProfile.isManager) {
    return 3;
  }

  return (pProfile.coefficient ?? 0) >= 400 || (pProfile.seniorityMonths ?? 0) >= 24 ? 2 : 1;
}

/// Les jours de congé d'ancienneté : 1 à 5 ans, 2 à 10 ans, 3 à 15 ans, 4 à 20 ans.
int syntecSeniorityDays(int? pYears) => switch (pYears ?? 0) {
  >= 20 => 4,
  >= 15 => 3,
  >= 10 => 2,
  >= 5 => 1,
  _ => 0,
};

/// Le maintien de salaire en maladie : jours à 100 % puis jours à 80 %, après un an d'ancienneté.
/// Un cadre a 90 jours à 100 % ; un ETAM de 1 à 5 ans 30 jours à 100 % puis 60 à 80 %, au-delà
/// 60 à 100 % puis 30 à 80 %. Sans un an, (0, 0).
(int, int) syntecSickDays(RightsProfile pProfile) {
  final vMonths = pProfile.seniorityMonths ?? 0;
  if (vMonths < 12) {
    return (0, 0);
  }
  if (pProfile.isManager) {
    return (90, 0);
  }

  return vMonths > 60 ? (60, 30) : (30, 60);
}

/// Les droits du poste [pProfile], rangés par sujet.
List<ConventionRight> syntecRights(RightsProfile pProfile) {
  final vYears = pProfile.seniorityYears;
  final vTrial = syntecTrialMonths(pProfile);
  final vNotice = syntecNoticeMonths(pProfile);
  final vSeniority = pProfile.seniorityMonths;
  final vLawNotice = vSeniority == null
      ? null
      : (vSeniority >= 24 ? 2 : (vSeniority >= 6 ? 1 : null));
  final (vFull, vPartial) = syntecSickDays(pProfile);

  ConventionRight family(RightKey pKey, RightValue pValue) => ConventionRight(
    key: pKey,
    group: RightGroup.family,
    convention: pValue,
    verdict: RightVerdict.lawLink,
    conventionUrl: _familyArticle,
    lawUrl: _law('l3142-1'),
  );

  return [
    ConventionRight(
      key: RightKey.vacationBonus,
      group: RightGroup.pay,
      convention: const RightValue(RightUnit.percent, 10),
      verdict: RightVerdict.lawNothing,
      conventionUrl: _conventionText,
    ),
    ConventionRight(
      key: RightKey.extraBonus,
      group: RightGroup.pay,
      convention: const RightValue.none(),
      law: const RightValue.none(),
      verdict: RightVerdict.same,
      conventionUrl: _conventionText,
    ),
    if (pProfile.isManager && (pProfile.coefficient ?? 0) >= 150)
      ConventionRight(
        key: RightKey.daysPackage,
        group: RightGroup.time,
        convention: const RightValue(RightUnit.days, 218, 120),
        verdict: RightVerdict.lawLink,
        conventionUrl: _conventionText,
        lawUrl: _law('l3121-64'),
      ),
    ConventionRight(
      key: RightKey.sundayWork,
      group: RightGroup.time,
      convention: const RightValue(RightUnit.percent, 100, 25),
      verdict: RightVerdict.lawNothing,
      conventionUrl: _conventionText,
    ),
    ConventionRight(
      key: RightKey.paidLeave,
      group: RightGroup.leave,
      convention: const RightValue(RightUnit.days, 25, 0, DayKind.working),
      law: const RightValue(RightUnit.days, 30, 0, DayKind.workable),
      verdict: RightVerdict.same,
      conventionUrl: _conventionText,
      lawUrl: _law('l3141-3'),
    ),
    ConventionRight(
      key: RightKey.seniorityLeave,
      group: RightGroup.leave,
      convention: RightValue(RightUnit.days, syntecSeniorityDays(vYears)),
      verdict: RightVerdict.lawNothing,
      conventionUrl: _conventionText,
    ),
    family(RightKey.marriage, const RightValue(RightUnit.days, 4, 0, DayKind.working)),
    family(RightKey.birth, const RightValue(RightUnit.days, 3, 0, DayKind.working)),
    family(RightKey.mourningSpouse, const RightValue(RightUnit.days, 3, 0, DayKind.working)),
    family(RightKey.mourningParent, const RightValue(RightUnit.days, 3, 0, DayKind.working)),
    family(RightKey.mourningChild, const RightValue(RightUnit.days, 14, 12, DayKind.working)),
    ConventionRight(
      key: RightKey.sickChild,
      group: RightGroup.family,
      convention: const RightValue(RightUnit.days, 3, 5, DayKind.workable),
      law: const RightValue(RightUnit.days, 3, 5, DayKind.workable),
      verdict: RightVerdict.same,
      conventionUrl: _familyArticle,
      lawUrl: _law('l1225-61'),
    ),
    ConventionRight(
      key: RightKey.sickPay,
      group: RightGroup.health,
      convention: RightValue(RightUnit.days, vFull, vPartial),
      law: const RightValue(RightUnit.days, 30, 30),
      verdict: RightVerdict.better,
      conventionUrl: _sickPage,
      lawUrl: _law('l1226-1'),
    ),
    ConventionRight(
      key: RightKey.maternity,
      group: RightGroup.health,
      convention: const RightValue(RightUnit.percent, 100),
      law: const RightValue.none(),
      verdict: RightVerdict.better,
      conventionUrl: _conventionText,
      lawUrl: _law('l1225-17'),
    ),
    ConventionRight(
      key: RightKey.trialPeriod,
      group: RightGroup.leaving,
      convention: RightValue(RightUnit.months, vTrial),
      law: RightValue(RightUnit.months, vTrial),
      verdict: RightVerdict.same,
      conventionUrl: _conventionText,
      lawUrl: _law('l1221-19'),
    ),
    ConventionRight(
      key: RightKey.notice,
      group: RightGroup.leaving,
      convention: RightValue(RightUnit.months, vNotice),
      law: vLawNotice == null ? null : RightValue(RightUnit.months, vLawNotice),
      verdict: vLawNotice == null
          ? RightVerdict.lawLink
          : (vNotice > vLawNotice ? RightVerdict.better : RightVerdict.same),
      conventionUrl: _conventionText,
      lawUrl: _law('l1234-1'),
    ),
    ConventionRight(
      key: RightKey.jobSearch,
      group: RightGroup.leaving,
      convention: const RightValue(RightUnit.days, 6, 0, DayKind.working),
      verdict: RightVerdict.lawNothing,
      conventionUrl: _conventionText,
    ),
    ConventionRight(
      key: RightKey.dismissalPay,
      group: RightGroup.leaving,
      convention: RightValue(RightUnit.none, 0, pProfile.isManager ? 1 : 0),
      law: const RightValue.none(),
      verdict: pProfile.isManager ? RightVerdict.better : RightVerdict.same,
      conventionUrl: _conventionText,
      lawUrl: Uri.parse('https://www.service-public.gouv.fr/particuliers/vosdroits/F987'),
    ),
  ];
}

/// Le profil de droits d'un poste lu sur les bulletins, ou null hors Syntec ou sans coefficient de
/// la grille (le statut ETAM ou cadre se lit sur le coefficient).
RightsProfile? syntecProfile(String? pConvention, String? pCoefficient, int? pSeniorityMonths) {
  if (!isSyntec(pConvention)) {
    return null;
  }
  final vLevel = syntecLevel(pCoefficient);
  if (vLevel == null) {
    return null;
  }

  return RightsProfile(
    isManager: vLevel.isManager,
    coefficient: vLevel.coefficient,
    seniorityMonths: pSeniorityMonths,
  );
}
