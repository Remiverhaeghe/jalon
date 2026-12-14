import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';
import '../logic/procedures.dart';

String paperKindLabel(AppLocalizations pTexts, PaperKind pKind) => switch (pKind) {
  PaperKind.payslip => pTexts.paperKindPayslip,
  PaperKind.rentReceipt => pTexts.paperKindRentReceipt,
  PaperKind.energyBill => pTexts.paperKindEnergyBill,
  PaperKind.phoneBill => pTexts.paperKindPhoneBill,
  PaperKind.bankStatement => pTexts.paperKindBankStatement,
  PaperKind.taxNotice => pTexts.paperKindTaxNotice,
  PaperKind.insuranceCertificate => pTexts.paperKindInsuranceCertificate,
  PaperKind.energyCheque => pTexts.paperKindEnergyCheque,
  PaperKind.identity => pTexts.paperKindIdentity,
  PaperKind.other => pTexts.paperKindOther,
};

String todoKindLabel(AppLocalizations pTexts, TodoKind pKind) => switch (pKind) {
  TodoKind.ask => pTexts.todoKindAsk,
  TodoKind.pay => pTexts.todoKindPay,
  TodoKind.appointment => pTexts.todoKindAppointment,
  TodoKind.improve => pTexts.todoKindImprove,
  TodoKind.other => pTexts.todoKindOther,
};

/// « novembre 2014 » pour un papier mensuel, « 2025 » pour un papier annuel.
String periodText(String pLocale, DateTime pPeriod, PaperCadence pCadence) {
  if (pCadence == PaperCadence.yearly) {
    return pPeriod.year.toString();
  }

  return DateFormat.yMMMM(pLocale).format(pPeriod);
}

/// Libellé d'un avancement de démarche.
String todoStageLabel(AppLocalizations pTexts, TodoStage pStage) => switch (pStage) {
  TodoStage.todo => pTexts.todoStageTodo,
  TodoStage.sent => pTexts.todoStageSent,
  TodoStage.waiting => pTexts.todoStageWaiting,
  TodoStage.incomplete => pTexts.todoStageIncomplete,
  TodoStage.accepted => pTexts.todoStageAccepted,
  TodoStage.refused => pTexts.todoStageRefused,
};

String procedureName(AppLocalizations pTexts, ProcedureId pId) => switch (pId) {
  ProcedureId.mdphRenewal => pTexts.procMdphRenewal,
  ProcedureId.mutualChange => pTexts.procMutualChange,
  ProcedureId.moving => pTexts.procMoving,
};

String procedureStepLabel(AppLocalizations pTexts, String pKey) => switch (pKey) {
  'mdphForm' => pTexts.procStepMdphForm,
  'mdphDoctor' => pTexts.procStepMdphDoctor,
  'mdphPapers' => pTexts.procStepMdphPapers,
  'mdphSend' => pTexts.procStepMdphSend,
  'mutualCompare' => pTexts.procStepMutualCompare,
  'mutualCancel' => pTexts.procStepMutualCancel,
  'mutualProof' => pTexts.procStepMutualProof,
  'movingCaf' => pTexts.procStepMovingCaf,
  'movingHealth' => pTexts.procStepMovingHealth,
  'movingTax' => pTexts.procStepMovingTax,
  'movingContracts' => pTexts.procStepMovingContracts,
  _ => pTexts.procStepMovingMail,
};
