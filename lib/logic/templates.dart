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
  });

  final TemplateId id;
  final DueFamily family;
  final BillingPeriod? period;
  final int? noticeDays;
  final int? everyMonths;
  final int? everyKm;
  final int? warrantyMonths;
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
];

/// Modèles d'une famille.
List<ItemTemplate> templatesFor(DueFamily pFamily) => [
  for (final vTemplate in itemTemplates)
    if (vTemplate.family == pFamily) vTemplate,
];
