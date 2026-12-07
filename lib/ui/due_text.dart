import '../l10n/gen/app_localizations.dart';
import '../logic/due.dart';
import '../logic/item.dart';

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
