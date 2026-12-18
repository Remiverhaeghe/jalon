import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/item.dart';
import '../logic/templates.dart';

/// « Aujourd'hui », « J-3 » ou « J+2 » selon l'écart en jours.
String dueLabel(AppLocalizations pTexts, int pDays) {
  if (pDays == 0) {
    return pTexts.dueToday;
  }

  return pDays > 0 ? pTexts.dueIn(pDays) : pTexts.dueLate(-pDays);
}

String familyLabel(AppLocalizations pTexts, DueFamily pFamily) => switch (pFamily) {
  DueFamily.subscription => pTexts.familySubscription,
  DueFamily.upkeep => pTexts.familyUpkeep,
  DueFamily.warranty => pTexts.familyWarranty,
};

String periodLabel(AppLocalizations pTexts, BillingPeriod pPeriod) => switch (pPeriod) {
  BillingPeriod.monthly => pTexts.periodMonthly,
  BillingPeriod.quarterly => pTexts.periodQuarterly,
  BillingPeriod.yearly => pTexts.periodYearly,
};

/// « Résilié » pour un abonnement, « Mis de côté » pour le reste.
String stoppedLabel(AppLocalizations pTexts, DueFamily pFamily) =>
    pFamily == DueFamily.subscription ? pTexts.stoppedBadge : pTexts.stoppedBadgeOther;

/// Action qui arrête un élément : « Marquer résilié » ou « Mettre de côté ».
String stopActionLabel(AppLocalizations pTexts, DueFamily pFamily) =>
    pFamily == DueFamily.subscription ? pTexts.stopItem : pTexts.stopItemOther;

/// Nom d'un modèle de création.
String templateName(AppLocalizations pTexts, TemplateId pId) => switch (pId) {
  TemplateId.streaming => pTexts.tplStreaming,
  TemplateId.mobilePlan => pTexts.tplMobilePlan,
  TemplateId.internetBox => pTexts.tplInternetBox,
  TemplateId.homeInsurance => pTexts.tplHomeInsurance,
  TemplateId.carInsurance => pTexts.tplCarInsurance,
  TemplateId.boiler => pTexts.tplBoiler,
  TemplateId.chimney => pTexts.tplChimney,
  TemplateId.smokeAlarm => pTexts.tplSmokeAlarm,
  TemplateId.oilChange => pTexts.tplOilChange,
  TemplateId.carInspection => pTexts.tplCarInspection,
  TemplateId.appliance => pTexts.tplAppliance,
  TemplateId.phone => pTexts.tplPhone,
  TemplateId.idCard => pTexts.tplIdCard,
  TemplateId.passport => pTexts.tplPassport,
  TemplateId.insuranceReview => pTexts.tplInsuranceReview,
  TemplateId.energyReview => pTexts.tplEnergyReview,
  TemplateId.quarterlyDeclaration => pTexts.tplQuarterlyDeclaration,
  TemplateId.mdphRights => pTexts.tplMdphRights,
  TemplateId.mobilityCard => pTexts.tplMobilityCard,
  TemplateId.solidarityHealth => pTexts.tplSolidarityHealth,
  TemplateId.dentist => pTexts.tplDentist,
  TemplateId.eyeExam => pTexts.tplEyeExam,
  TemplateId.healthCheckup => pTexts.tplHealthCheckup,
  TemplateId.prescriptionRenewal => pTexts.tplPrescriptionRenewal,
  TemplateId.petVaccine => pTexts.tplPetVaccine,
  TemplateId.petDewormer => pTexts.tplPetDewormer,
  TemplateId.petFleaTick => pTexts.tplPetFleaTick,
  TemplateId.vetCheckup => pTexts.tplVetCheckup,
};
