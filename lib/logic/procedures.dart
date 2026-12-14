import 'papers.dart';

/// Démarches courantes : un dossier et les choses à faire pour la mener.
enum ProcedureId { mdphRenewal, mutualChange, moving, carYear }

class ProcedureStep {
  const ProcedureStep(this.kind, this.key);

  final TodoKind kind;

  /// Clé du texte de l'étape (voir `procedureStepLabel`).
  final String key;
}

/// Les étapes de chaque démarche, dans l'ordre où on les fait.
const procedureSteps = {
  ProcedureId.mdphRenewal: [
    ProcedureStep(TodoKind.ask, 'mdphForm'),
    ProcedureStep(TodoKind.appointment, 'mdphDoctor'),
    ProcedureStep(TodoKind.ask, 'mdphPapers'),
    ProcedureStep(TodoKind.other, 'mdphSend'),
  ],
  ProcedureId.mutualChange: [
    ProcedureStep(TodoKind.improve, 'mutualCompare'),
    ProcedureStep(TodoKind.ask, 'mutualCancel'),
    ProcedureStep(TodoKind.other, 'mutualProof'),
  ],
  ProcedureId.moving: [
    ProcedureStep(TodoKind.other, 'movingCaf'),
    ProcedureStep(TodoKind.other, 'movingHealth'),
    ProcedureStep(TodoKind.other, 'movingTax'),
    ProcedureStep(TodoKind.other, 'movingContracts'),
    ProcedureStep(TodoKind.other, 'movingMail'),
  ],
  ProcedureId.carYear: [
    ProcedureStep(TodoKind.appointment, 'carInspection'),
    ProcedureStep(TodoKind.improve, 'carInsurance'),
    ProcedureStep(TodoKind.other, 'carPapers'),
  ],
};
