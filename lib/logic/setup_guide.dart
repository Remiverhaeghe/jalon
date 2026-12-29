/// Le guide de démarrage : ce qu'il faut à une personne pour que l'appli fasse son bilan, étape par
/// étape. Rien n'est obligatoire : chaque étape peut être laissée de côté (« pas concerné »).
library;

import 'papers.dart';

/// Les étapes du guide, rangées en deux groupes : le bilan de l'argent et le foyer.
enum GuideStep {
  statements(GuideGroup.money),
  payslip(GuideGroup.money),
  taxNotice(GuideGroup.money),
  loans(GuideGroup.money),
  holdings(GuideGroup.money),
  pension(GuideGroup.money),
  homeInsurance(GuideGroup.home),
  identity(GuideGroup.home),
  rentalUnit(GuideGroup.home),
  rentReceipt(GuideGroup.home),
  car(GuideGroup.home);

  const GuideStep(this.group);

  final GuideGroup group;
}

enum GuideGroup { money, home }

/// Ce que la personne veut préparer : le guide ne montre alors que les étapes qui y servent.
enum GuideGoal { all, overview, tax, rental, car, retirement }

/// Les étapes utiles à [pGoal], dans l'ordre où on les fait.
List<GuideStep> guideSteps(GuideGoal pGoal) => switch (pGoal) {
  GuideGoal.all => GuideStep.values,
  GuideGoal.overview => [
    GuideStep.statements,
    GuideStep.payslip,
    GuideStep.taxNotice,
    GuideStep.loans,
    GuideStep.holdings,
    GuideStep.pension,
  ],
  GuideGoal.tax => [
    GuideStep.taxNotice,
    GuideStep.payslip,
    GuideStep.rentalUnit,
    GuideStep.rentReceipt,
    GuideStep.loans,
  ],
  GuideGoal.rental => [
    GuideStep.rentalUnit,
    GuideStep.rentReceipt,
    GuideStep.homeInsurance,
    GuideStep.loans,
  ],
  GuideGoal.car => [GuideStep.car, GuideStep.homeInsurance],
  GuideGoal.retirement => [GuideStep.pension, GuideStep.holdings, GuideStep.payslip],
};

/// Où l'étape se fait : l'écran des papiers, des crédits ou des placements.
enum GuideTarget { papers, loans, holdings, rental, car }

/// L'écran qui ajoute ce que demande [pStep].
GuideTarget guideTarget(GuideStep pStep) => switch (pStep) {
  GuideStep.loans => GuideTarget.loans,
  GuideStep.holdings => GuideTarget.holdings,
  GuideStep.rentalUnit => GuideTarget.rental,
  GuideStep.car => GuideTarget.car,
  _ => GuideTarget.papers,
};

/// Combien de mois de relevés de compte suffisent pour compter l'étape comme faite.
const guideStatementMonths = 3;

/// Ce que l'appli sait déjà d'une personne.
class GuideFacts {
  const GuideFacts({
    this.paperKinds = const {},
    this.statementMonths = 0,
    this.loans = 0,
    this.holdings = 0,
    this.rentalUnits = 0,
    this.cars = 0,
  });

  /// Les types de papiers déjà rangés pour cette personne.
  final Set<PaperKind> paperKinds;

  /// Mois distincts de relevés de compte rangés dans les douze derniers mois.
  final int statementMonths;

  final int loans;
  final int holdings;
  final int rentalUnits;
  final int cars;
}

/// État d'une étape : faite, à moitié faite (relevés en route), à faire, ou laissée de côté.
enum GuideState { done, partial, todo, skipped }

/// L'état de [pStep] d'après [pFacts] ; [pSkipped] pèse seulement tant que l'étape n'est pas faite.
GuideState guideState(GuideStep pStep, GuideFacts pFacts, Set<GuideStep> pSkipped) {
  final vDone = switch (pStep) {
    GuideStep.statements => pFacts.statementMonths >= guideStatementMonths,
    GuideStep.payslip => pFacts.paperKinds.contains(PaperKind.payslip),
    GuideStep.taxNotice => pFacts.paperKinds.contains(PaperKind.taxNotice),
    GuideStep.loans => pFacts.loans > 0,
    GuideStep.holdings =>
      pFacts.holdings > 0 || pFacts.paperKinds.contains(PaperKind.lifeInsurance),
    GuideStep.pension => pFacts.paperKinds.contains(PaperKind.pensionStatement),
    GuideStep.homeInsurance => pFacts.paperKinds.contains(PaperKind.insuranceCertificate),
    GuideStep.identity => pFacts.paperKinds.contains(PaperKind.identity),
    GuideStep.rentalUnit => pFacts.rentalUnits > 0,
    GuideStep.rentReceipt => pFacts.paperKinds.contains(PaperKind.rentReceipt),
    GuideStep.car => pFacts.cars > 0,
  };
  if (vDone) {
    return GuideState.done;
  }
  if (pSkipped.contains(pStep)) {
    return GuideState.skipped;
  }

  return pStep == GuideStep.statements && pFacts.statementMonths > 0
      ? GuideState.partial
      : GuideState.todo;
}

/// Combien d'étapes sont réglées (faites ou laissées de côté) sur le total.
({int settled, int total}) guideProgress(
  GuideFacts pFacts,
  Set<GuideStep> pSkipped, [
  GuideGoal pGoal = GuideGoal.all,
]) {
  final vSteps = guideSteps(pGoal);
  final vSettled = vSteps
      .where(
        (pStep) =>
            guideState(pStep, pFacts, pSkipped) == GuideState.done ||
            guideState(pStep, pFacts, pSkipped) == GuideState.skipped,
      )
      .length;

  return (settled: vSettled, total: vSteps.length);
}

/// Ce que l'appli sait des papiers de [pFolderId] : types rangés et mois de relevés des douze derniers
/// mois avant [pNow].
({Set<PaperKind> kinds, int statementMonths}) guidePaperFacts(
  Iterable<Paper> pPapers,
  String pFolderId,
  DateTime pNow,
) {
  final vSince = DateTime(pNow.year - 1, pNow.month);
  final vOwn = pPapers.where((pOne) => pOne.folderId == pFolderId && !pOne.archived).toList();

  return (
    kinds: {for (final vOne in vOwn) vOne.kind},
    statementMonths: {
      for (final vOne in vOwn)
        if (vOne.kind == PaperKind.bankStatement && !vOne.period.isBefore(vSince))
          DateTime(vOne.period.year, vOne.period.month),
    }.length,
  );
}

/// La prochaine étape à faire après [pAfter] parmi les étapes de [pGoal] ; null quand il n'y en a plus.
GuideStep? guideNext(
  GuideStep pAfter,
  GuideFacts pFacts,
  Set<GuideStep> pSkipped,
  GuideGoal pGoal,
) {
  final vSteps = guideSteps(pGoal);
  final vAt = vSteps.indexOf(pAfter);
  for (final vStep in [...vSteps.skip(vAt + 1), ...vSteps.take(vAt < 0 ? 0 : vAt)]) {
    final vState = guideState(vStep, pFacts, pSkipped);
    if (vState == GuideState.todo || vState == GuideState.partial) {
      return vStep;
    }
  }

  return null;
}

/// Les étapes de [pGoal] qui restent à faire, pour la demande faite à la personne.
List<GuideStep> guideMissing(GuideFacts pFacts, Set<GuideStep> pSkipped, GuideGoal pGoal) => [
  for (final vStep in guideSteps(pGoal))
    if (guideState(vStep, pFacts, pSkipped) case GuideState.todo || GuideState.partial) vStep,
];
