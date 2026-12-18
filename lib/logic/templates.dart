import 'due.dart';
import 'item.dart';

/// Modèles proposés à la création : un nom courant et des valeurs de départ, modifiables.
enum TemplateId {
  streaming,
  mobilePlan,
  internetBox,
  homeInsurance,
  carInsurance,
  boiler,
  chimney,
  smokeAlarm,
  oilChange,
  carInspection,
  appliance,
  phone,
  idCard,
  passport,
  insuranceReview,
  energyReview,
  quarterlyDeclaration,
  mdphRights,
  mobilityCard,
  solidarityHealth,
  dentist,
  eyeExam,
  healthCheckup,
  prescriptionRenewal,
  petVaccine,
  petDewormer,
  petFleaTick,
  vetCheckup,
}

class ItemTemplate {
  const ItemTemplate(
    this.id,
    this.family, {
    this.period,
    this.noticeDays,
    this.everyMonths,
    this.everyKm,
    this.warrantyMonths,
    this.remindDays,
  });

  final TemplateId id;
  final DueFamily family;
  final BillingPeriod? period;
  final int? noticeDays;
  final int? everyMonths;
  final int? everyKm;
  final int? warrantyMonths;

  /// Délais de rappel proposés (jours avant l'échéance), à la place de ceux de la famille.
  final List<int>? remindDays;
}

/// Tous les modèles. La garantie de 24 mois est la garantie légale de conformité en France.
const itemTemplates = [
  ItemTemplate(TemplateId.streaming, DueFamily.subscription, period: BillingPeriod.monthly),
  ItemTemplate(TemplateId.mobilePlan, DueFamily.subscription, period: BillingPeriod.monthly),
  ItemTemplate(TemplateId.internetBox, DueFamily.subscription, period: BillingPeriod.monthly),
  ItemTemplate(
    TemplateId.homeInsurance,
    DueFamily.subscription,
    period: BillingPeriod.yearly,
    noticeDays: 60,
  ),
  ItemTemplate(
    TemplateId.carInsurance,
    DueFamily.subscription,
    period: BillingPeriod.yearly,
    noticeDays: 60,
  ),
  ItemTemplate(TemplateId.boiler, DueFamily.upkeep, everyMonths: 12),
  ItemTemplate(TemplateId.chimney, DueFamily.upkeep, everyMonths: 12),
  ItemTemplate(TemplateId.smokeAlarm, DueFamily.upkeep, everyMonths: 12),
  ItemTemplate(TemplateId.oilChange, DueFamily.upkeep, everyMonths: 12, everyKm: 15000),
  ItemTemplate(TemplateId.carInspection, DueFamily.upkeep, everyMonths: 24),
  ItemTemplate(TemplateId.appliance, DueFamily.warranty, warrantyMonths: 24),
  ItemTemplate(TemplateId.phone, DueFamily.warranty, warrantyMonths: 24),
  // Validité d'un papier : la date d'achat est le jour de délivrance, la fin se calcule
  ItemTemplate(TemplateId.idCard, DueFamily.warranty, warrantyMonths: 120),
  ItemTemplate(TemplateId.passport, DueFamily.warranty, warrantyMonths: 120),
  // Rappel annuel de mettre les offres en concurrence
  ItemTemplate(TemplateId.insuranceReview, DueFamily.upkeep, everyMonths: 12),
  ItemTemplate(TemplateId.energyReview, DueFamily.upkeep, everyMonths: 12),
  // Déclaration de ressources à la Caf, tous les trois mois (AAH, RSA, prime d'activité)
  ItemTemplate(TemplateId.quarterlyDeclaration, DueFamily.upkeep, everyMonths: 3),
  // Droits qui se renouvellent : prévenir six mois avant la fin laisse le temps d'un dossier
  ItemTemplate(
    TemplateId.mdphRights,
    DueFamily.warranty,
    warrantyMonths: 60,
    remindDays: [180, 90, 30],
  ),
  ItemTemplate(
    TemplateId.mobilityCard,
    DueFamily.warranty,
    warrantyMonths: 60,
    remindDays: [180, 90, 30],
  ),
  ItemTemplate(
    TemplateId.solidarityHealth,
    DueFamily.warranty,
    warrantyMonths: 12,
    remindDays: [120, 60, 30],
  ),
  // Santé : le nom de la personne se met dans le groupe, une échéance par personne
  ItemTemplate(TemplateId.dentist, DueFamily.upkeep, everyMonths: 12),
  ItemTemplate(TemplateId.eyeExam, DueFamily.upkeep, everyMonths: 24),
  ItemTemplate(TemplateId.healthCheckup, DueFamily.upkeep, everyMonths: 12),
  // Ordonnance à renouveler : prévenir assez tôt pour obtenir un rendez-vous
  ItemTemplate(
    TemplateId.prescriptionRenewal,
    DueFamily.upkeep,
    everyMonths: 3,
    remindDays: [14, 7, 3],
  ),
  // Animaux : le nom de l'animal se met dans le groupe
  ItemTemplate(TemplateId.petVaccine, DueFamily.upkeep, everyMonths: 12, remindDays: [30, 7]),
  ItemTemplate(TemplateId.petDewormer, DueFamily.upkeep, everyMonths: 3),
  ItemTemplate(TemplateId.petFleaTick, DueFamily.upkeep, everyMonths: 1, remindDays: [3, 1]),
  ItemTemplate(TemplateId.vetCheckup, DueFamily.upkeep, everyMonths: 12),
];

/// Modèles d'une famille.
List<ItemTemplate> templatesFor(DueFamily pFamily) => [
  for (final vTemplate in itemTemplates)
    if (vTemplate.family == pFamily) vTemplate,
];
