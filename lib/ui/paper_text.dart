import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';
import '../logic/people.dart';
import '../logic/procedures.dart';
import '../storage/paper_store.dart';
import '../logic/identity_documents.dart';

String paperKindLabel(AppLocalizations pTexts, PaperKind pKind) => switch (pKind) {
  PaperKind.payslip => pTexts.paperKindPayslip,
  PaperKind.rentReceipt => pTexts.paperKindRentReceipt,
  PaperKind.energyBill => pTexts.paperKindEnergyBill,
  PaperKind.phoneBill => pTexts.paperKindPhoneBill,
  PaperKind.bankStatement => pTexts.paperKindBankStatement,
  PaperKind.taxNotice => pTexts.paperKindTaxNotice,
  PaperKind.insuranceCertificate => pTexts.paperKindInsuranceCertificate,
  PaperKind.lifeInsurance => pTexts.paperKindLifeInsurance,
  PaperKind.pensionStatement => pTexts.paperKindPensionStatement,
  PaperKind.energyCheque => pTexts.paperKindEnergyCheque,
  PaperKind.employmentContract => pTexts.paperKindEmploymentContract,
  PaperKind.identity => pTexts.paperKindIdentity,
  PaperKind.investmentSheet => pTexts.paperKindInvestmentSheet,
  PaperKind.loan => pTexts.paperKindLoan,
  PaperKind.subscriptionContract => pTexts.paperKindSubscriptionContract,
  PaperKind.carPaper => pTexts.paperKindCar,
  PaperKind.carInsurance => pTexts.paperKindCarInsurance,
  PaperKind.savingsStatement => pTexts.paperKindSavings,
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
  ProcedureId.carYear => pTexts.procCarYear,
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
  'carInspection' => pTexts.procStepCarInspection,
  'carInsurance' => pTexts.procStepCarInsurance,
  'carPapers' => pTexts.procStepCarPapers,
  _ => pTexts.procStepMovingMail,
};

/// Le dossier en lignes de texte pour le PDF : ce qui manque, ce qu'on a, les démarches avec leur
/// avancement et leur journal. Rien d'autre que ce que l'appli sait déjà.
List<String> folderSummaryLines(
  AppLocalizations pTexts,
  String pLocale,
  PaperData pData,
  String pFolderId,
  DateTime pNow,
) {
  final vRules = [
    for (final vRule in pData.rules)
      if (vRule.folderId == pFolderId) vRule,
  ];
  final vPapers = [
    for (final vPaper in pData.papers)
      if (vPaper.folderId == pFolderId) vPaper,
  ];
  final vMissing = findMissing(vRules, vPapers, pNow);
  final vTodos = [
    for (final vTodo in pData.todos)
      if (vTodo.folderId == pFolderId) vTodo,
  ];
  final vIdentities = [
    for (final vDocument in pData.identities)
      if (vDocument.folderId == pFolderId) vDocument,
  ];
  String paperLine(PaperKind pKind, DateTime pPeriod, PaperCadence pCadence) =>
      '- ${pTexts.folderExportPaper(paperKindLabel(pTexts, pKind), periodText(pLocale, pPeriod, pCadence))}';

  return [
    pTexts.folderExportMadeOn(formatFrenchDate(pNow)),
    '',
    '# ${pTexts.folderExportMissing}',
    if (vMissing.isEmpty) '- ${pTexts.folderExportNothing}',
    for (final vItem in vMissing)
      paperLine(vItem.rule.kind, vItem.period, vItem.rule.effectiveCadence),
    '',
    '# ${pTexts.folderExportHave}',
    if (vPapers.isEmpty) '- ${pTexts.folderExportNothing}',
    for (final vPaper in vPapers) paperLine(vPaper.kind, vPaper.period, vPaper.kind.cadence),
    '',
    '# ${pTexts.folderExportTodos}',
    if (vTodos.isEmpty) '- ${pTexts.folderExportNothing}',
    for (final vTodo in vTodos) ...[
      '- ${vTodo.title} : ${vTodo.done ? pTexts.folderExportDone : todoStageLabel(pTexts, vTodo.stage)}'
          '${vTodo.sentOn == null ? '' : ' (${pTexts.folderExportSent(formatFrenchDate(vTodo.sentOn!))})'}',
      for (final vNote in vTodo.notes) '    ${formatFrenchDate(vNote.on)} : ${vNote.text}',
    ],
    if (vIdentities.isNotEmpty) ...[
      '',
      '# ${pTexts.identityTitle}',
      for (final vDocument in vIdentities)
        '- ${identityKindText(pTexts, vDocument.kind)}'
            '${vDocument.label.isEmpty ? '' : ' · ${vDocument.label}'} : '
            '${vDocument.expires == null ? pTexts.identityNoEnd : pTexts.identityExpiresOn(formatFrenchDate(vDocument.expires!))}',
    ],
  ];
}

/// Nom d'un type de pièce d'identité.
String identityKindText(AppLocalizations pTexts, IdentityKind pKind) => switch (pKind) {
  IdentityKind.idCard => pTexts.identityKindIdCard,
  IdentityKind.passport => pTexts.identityKindPassport,
  IdentityKind.drivingLicence => pTexts.identityKindLicence,
  IdentityKind.other => pTexts.identityKindOther,
};
