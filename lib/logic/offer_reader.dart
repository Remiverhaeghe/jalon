/// Lecture d'une offre d'emploi ou d'une promesse d'embauche à partir de son texte : brut annuel,
/// treizième mois, taux d'activité, congés. Ce ne sont que des propositions, à valider.
library;

import 'invoice_reader.dart' show plain;

/// Ce qu'on a cru lire ; chaque champ reste vide quand rien de sûr n'a été trouvé.
class OfferGuess {
  const OfferGuess({
    this.annualCents,
    this.months,
    this.percent,
    this.leaveDays,
    this.benefitsCents,
    this.name,
    this.skills = const [],
  });

  /// Brut annuel en centimes, tel que l'offre le dit ou calculé depuis un brut mensuel.
  final int? annualCents;

  /// 13 quand l'offre parle d'un treizième mois, sinon null (12 par défaut).
  final int? months;

  /// Taux d'activité de l'offre, de 10 à 99 ; null à temps plein ou quand rien n'est dit.
  final int? percent;

  /// Jours de congés par an.
  final int? leaveDays;

  /// Avantages mensuels en centimes ; seulement quand un échange les donne.
  final int? benefitsCents;

  /// Nom de l'offre ; seulement quand un échange le donne.
  final String? name;

  /// Compétences citées par l'offre, dans l'ordre de la liste connue.
  final List<String> skills;

  bool get isEmpty =>
      annualCents == null &&
      months == null &&
      percent == null &&
      leaveDays == null &&
      benefitsCents == null &&
      name == null &&
      skills.isEmpty;
}

/// Compétences techniques reconnues, avec la façon de les écrire à l'écran. La clé est écrite sans
/// accent ni majuscule.
const knownSkills = {
  'python': 'Python',
  'php': 'PHP',
  'symfony': 'Symfony',
  'java': 'Java',
  'javascript': 'JavaScript',
  'typescript': 'TypeScript',
  'node.js': 'Node.js',
  'react': 'React',
  'vue.js': 'Vue.js',
  'angular': 'Angular',
  'flutter': 'Flutter',
  'dart': 'Dart',
  'kotlin': 'Kotlin',
  'swift': 'Swift',
  'c#': 'C#',
  '.net': '.NET',
  'c++': 'C++',
  'sql': 'SQL',
  'postgresql': 'PostgreSQL',
  'mysql': 'MySQL',
  'git': 'Git',
  'linux': 'Linux',
  'docker': 'Docker',
  'kubernetes': 'Kubernetes',
  'aws': 'AWS',
  'azure': 'Azure',
  'terraform': 'Terraform',
  'ansible': 'Ansible',
  'jenkins': 'Jenkins',
  'ci/cd': 'CI/CD',
  'devops': 'DevOps',
  'scrum': 'Scrum',
  'agile': 'Agile',
};

/// Les compétences de [knownSkills] que [pText] cite, chacune une fois.
List<String> readSkills(String pText) {
  final vText = plain(pText);

  return [
    for (final vEntry in knownSkills.entries)
      if (RegExp('(?<![a-z0-9])${RegExp.escape(vEntry.key)}(?![a-z0-9])').hasMatch(vText))
        vEntry.value,
  ];
}

/// Un montant (« 45 000 », « 45.000,50 », « 3750 ») suivi de € ou « euros ».
const _amount = r'(\d{1,3}(?:[ .]\d{3})+|\d{3,7})(?:,(\d{1,2}))?\s*(?:€|euros?)';

/// Brut annuel plausible, en centimes : de 10 000 € à 500 000 €.
bool _plausibleAnnual(int pCents) => pCents >= 1000000 && pCents <= 50000000;

int _cents(RegExpMatch pMatch) {
  final vWhole = int.parse(pMatch.group(1)!.replaceAll(RegExp(r'[ .]'), ''));
  final vDecimals = (pMatch.group(2) ?? '').padRight(2, '0');

  return vWhole * 100 + (vDecimals.isEmpty ? 0 : int.parse(vDecimals));
}

int? _firstAmount(String pText, List<String> pPatterns) {
  for (final vPattern in pPatterns) {
    final vMatch = RegExp(vPattern).firstMatch(pText);
    if (vMatch != null) {
      return _cents(vMatch);
    }
  }

  return null;
}

/// Lit [pText] et propose ce qu'il dit de l'offre.
OfferGuess readOffer(String pText) {
  final vText = plain(pText.replaceAll(RegExp(r'[\u00a0\u202f]'), ' '));
  final vThirteenth = RegExp(r'(?:\b13\s*(?:e|eme)?\s*mois|treizieme\s+mois)').hasMatch(vText);
  final vMonths = vThirteenth ? 13 : 12;
  var vAnnual = _firstAmount(vText, [
    '(?:brut|brute|bruts)\\s+annuel(?:le|s)?[^\\d\\n]{0,30}?$_amount',
    'annuel(?:le|s)?\\s+brut(?:e|s)?[^\\d\\n]{0,30}?$_amount',
    '$_amount\\s*(?:brut|brute|bruts)?\\s*(?:par an|annuel|/\\s*an\\b)',
  ]);
  if (vAnnual == null) {
    final vMonthly = _firstAmount(vText, [
      '(?:salaire|remuneration)[^\\n]{0,40}?mensuel(?:le)?[^\\d\\n]{0,15}?brut(?:e)?[^\\d\\n]{0,30}?$_amount',
      'brut(?:e)?\\s+mensuel(?:le)?[^\\d\\n]{0,30}?$_amount',
    ]);
    vAnnual = vMonthly == null ? null : vMonthly * vMonths;
  }
  if (vAnnual != null && !_plausibleAnnual(vAnnual)) {
    vAnnual = null;
  }
  final vPercentText =
      RegExp(
        r"(?:temps partiel|taux d.activite|quotite de travail)[^\d\n]{0,25}?(\d{2,3})\s*%",
      ).firstMatch(vText)?[1] ??
      RegExp(r"(\d{2,3})\s*%\s*d.un temps (?:plein|complet)").firstMatch(vText)?[1];
  final vPercent = vPercentText == null ? null : int.parse(vPercentText);
  final vLeaveText =
      RegExp(r'(\d{2})\s*jours?\s*(?:ouvres|ouvrables)?\s*de\s*conges').firstMatch(vText)?[1] ??
      RegExp(r'conges\s+payes[^\d\n]{0,30}?(\d{2})\s*jours').firstMatch(vText)?[1];
  final vLeave = vLeaveText == null ? null : int.parse(vLeaveText);

  return OfferGuess(
    annualCents: vAnnual,
    months: vMonths == 13 ? 13 : null,
    percent: vPercent != null && vPercent >= 10 && vPercent < 100 ? vPercent : null,
    leaveDays: vLeave != null && vLeave >= 20 && vLeave <= 60 ? vLeave : null,
    skills: readSkills(pText),
  );
}
