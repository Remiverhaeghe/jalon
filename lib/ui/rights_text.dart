import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/convention_rights.dart';

String rightGroupName(AppLocalizations pTexts, RightGroup pGroup) => switch (pGroup) {
  RightGroup.pay => pTexts.rightGroupPay,
  RightGroup.leave => pTexts.rightGroupLeave,
  RightGroup.family => pTexts.rightGroupFamily,
  RightGroup.health => pTexts.rightGroupHealth,
  RightGroup.leaving => pTexts.rightGroupLeaving,
  RightGroup.time => pTexts.rightGroupTime,
};

IconData rightGroupIcon(RightGroup pGroup) => switch (pGroup) {
  RightGroup.pay => Icons.savings_outlined,
  RightGroup.leave => Icons.beach_access_outlined,
  RightGroup.family => Icons.family_restroom_outlined,
  RightGroup.health => Icons.health_and_safety_outlined,
  RightGroup.leaving => Icons.exit_to_app_outlined,
  RightGroup.time => Icons.schedule_outlined,
};

String rightTitle(AppLocalizations pTexts, RightKey pKey) => switch (pKey) {
  RightKey.vacationBonus => pTexts.rightVacationBonus,
  RightKey.extraBonus => pTexts.rightExtraBonus,
  RightKey.paidLeave => pTexts.rightPaidLeave,
  RightKey.seniorityLeave => pTexts.rightSeniorityLeave,
  RightKey.marriage => pTexts.rightMarriage,
  RightKey.birth => pTexts.rightBirth,
  RightKey.mourningSpouse => pTexts.rightMourningSpouse,
  RightKey.mourningParent => pTexts.rightMourningParent,
  RightKey.mourningChild => pTexts.rightMourningChild,
  RightKey.sickChild => pTexts.rightSickChild,
  RightKey.sickPay => pTexts.rightSickPay,
  RightKey.maternity => pTexts.rightMaternity,
  RightKey.trialPeriod => pTexts.rightTrialPeriod,
  RightKey.notice => pTexts.rightNotice,
  RightKey.jobSearch => pTexts.rightJobSearch,
  RightKey.dismissalPay => pTexts.rightDismissalPay,
  RightKey.daysPackage => pTexts.rightDaysPackage,
  RightKey.sundayWork => pTexts.rightSundayWork,
};

/// Ce que dit la convention, ou la loi quand [pLaw] est vrai, sur ce droit ; null quand la valeur
/// de la loi n'est pas relevée (un lien mène à son article).
String? rightValueText(AppLocalizations pTexts, ConventionRight pRight, {required bool pLaw}) {
  final vValue = pLaw ? pRight.law : pRight.convention;
  if (vValue == null) {
    return null;
  }

  return switch (pRight.key) {
    RightKey.vacationBonus => pTexts.rightVacationBonusValue(vValue.amount),
    RightKey.extraBonus => pTexts.rightExtraNone,
    RightKey.seniorityLeave => pTexts.rightSeniorityValue(vValue.amount),
    RightKey.mourningChild => pTexts.rightMourningChildConv(vValue.amount, vValue.extra),
    RightKey.sickChild => pTexts.rightSickChildConv(vValue.amount, vValue.extra),
    RightKey.sickPay =>
      pLaw
          ? pTexts.rightSickLaw
          : (vValue.amount == 0
                ? pTexts.rightSickNone
                : (vValue.extra == 0
                      ? pTexts.rightSickFull(vValue.amount)
                      : pTexts.rightSickPartial(vValue.amount, vValue.extra))),
    RightKey.maternity => pLaw ? pTexts.rightMaternityLaw : pTexts.rightMaternityConv,
    RightKey.dismissalPay =>
      pLaw
          ? pTexts.rightDismissalLaw
          : (vValue.extra == 1 ? pTexts.rightDismissalManager : pTexts.rightDismissalEtam),
    RightKey.daysPackage => pTexts.rightDaysPackageConv(vValue.amount, vValue.extra),
    RightKey.sundayWork => pTexts.rightSundayConv(vValue.amount, vValue.extra),
    RightKey.notice when vValue.extra == 1 => pTexts.rightNoticeAtLeast(vValue.amount),
    RightKey.jobSearch => pTexts.rightJobSearchConv(vValue.amount),
    _ => switch (vValue.unit) {
      RightUnit.months => pTexts.rightMonths(vValue.amount),
      RightUnit.days => switch (vValue.dayKind) {
        DayKind.working => pTexts.rightDaysWorking(vValue.amount),
        DayKind.workable => pTexts.rightDaysWorkable(vValue.amount),
        null => pTexts.rightDays(vValue.amount),
      },
      RightUnit.percent => '${vValue.amount} %',
      RightUnit.none => pTexts.rightExtraNone,
    },
  };
}

String rightVerdictText(AppLocalizations pTexts, RightVerdict pVerdict) => switch (pVerdict) {
  RightVerdict.better => pTexts.rightBetter,
  RightVerdict.same => pTexts.rightSame,
  RightVerdict.lawNothing => pTexts.rightLawNothing,
  RightVerdict.lawLink => pTexts.rightLawLink,
};

IconData rightVerdictIcon(RightVerdict pVerdict) => switch (pVerdict) {
  RightVerdict.better => Icons.arrow_circle_up_outlined,
  RightVerdict.same => Icons.drag_handle,
  RightVerdict.lawNothing => Icons.star_outline,
  RightVerdict.lawLink => Icons.gavel_outlined,
};
