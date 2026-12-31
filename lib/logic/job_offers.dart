/// Les offres d'emploi gardées pour les comparer côte à côte : un nom et les chiffres saisis.
library;

class JobOffer {
  const JobOffer({
    required this.id,
    required this.name,
    required this.annualCents,
    this.months = 12,
    this.percent = 100,
    this.benefitsCents = 0,
    this.leaveDays,
    this.skills = const [],
  });

  final String id;
  final String name;

  /// Brut annuel proposé, en centimes.
  final int annualCents;

  /// Mois de salaire par an (12 ou 13) et taux d'activité de l'offre.
  final int months;
  final int percent;

  /// Avantages mensuels de l'offre (tickets, mutuelle…), en centimes.
  final int benefitsCents;
  final int? leaveDays;

  /// Compétences citées par l'offre.
  final List<String> skills;

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'annual': annualCents,
    'months': months,
    'percent': percent,
    'benefits': benefitsCents,
    if (leaveDays != null) 'leave': leaveDays,
    if (skills.isNotEmpty) 'skills': skills,
  };

  static JobOffer? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vId = pJson['id'];
    final vName = pJson['name'];
    final vAnnual = pJson['annual'];
    if (vId is! String || vName is! String || vAnnual is! int || vAnnual <= 0) {
      return null;
    }
    final vMonths = pJson['months'];
    final vPercent = pJson['percent'];
    final vBenefits = pJson['benefits'];
    final vLeave = pJson['leave'];
    final vSkills = pJson['skills'];

    return JobOffer(
      id: vId,
      name: vName,
      annualCents: vAnnual,
      months: vMonths == 13 ? 13 : 12,
      percent: vPercent is int && vPercent >= 10 && vPercent <= 100 ? vPercent : 100,
      benefitsCents: vBenefits is int && vBenefits > 0 ? vBenefits : 0,
      leaveDays: vLeave is int && vLeave > 0 ? vLeave : null,
      skills: [
        if (vSkills is List<Object?>)
          for (final vSkill in vSkills)
            if (vSkill is String && vSkill.trim().isNotEmpty) vSkill.trim(),
      ],
    );
  }
}

List<JobOffer> offersFromJson(Object? pJson) => [
  if (pJson is List<Object?>)
    for (final vRaw in pJson)
      if (JobOffer.fromJson(vRaw) case final JobOffer vOne) vOne,
];

List<Object?> offersToJson(List<JobOffer> pOffers) => [for (final vOne in pOffers) vOne.toJson()];

/// [pOffers] avec [pNew] posée : elle remplace celle du même identifiant, sinon elle s'ajoute.
List<JobOffer> withOffer(List<JobOffer> pOffers, JobOffer pNew) => [
  for (final vOne in pOffers)
    if (vOne.id != pNew.id) vOne,
  pNew,
];

List<JobOffer> withoutOffer(List<JobOffer> pOffers, String pId) => [
  for (final vOne in pOffers)
    if (vOne.id != pId) vOne,
];
