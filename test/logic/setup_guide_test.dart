import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/setup_guide.dart';

void main() {
  test('sans rien, toutes les étapes sont à faire et rien ne bloque', () {
    const vFacts = GuideFacts();

    for (final vStep in GuideStep.values) {
      expect(guideState(vStep, vFacts, const {}), GuideState.todo);
    }
    expect(guideProgress(vFacts, const {}), (settled: 0, total: GuideStep.values.length));
  });

  test('les papiers rangés, les crédits et les placements valident leurs étapes', () {
    const vFacts = GuideFacts(
      paperKinds: {PaperKind.payslip, PaperKind.lifeInsurance, PaperKind.identity},
      statementMonths: 3,
      loans: 1,
    );

    expect(guideState(GuideStep.payslip, vFacts, const {}), GuideState.done);
    expect(guideState(GuideStep.statements, vFacts, const {}), GuideState.done);
    expect(guideState(GuideStep.loans, vFacts, const {}), GuideState.done);
    expect(guideState(GuideStep.holdings, vFacts, const {}), GuideState.done);
    expect(guideState(GuideStep.identity, vFacts, const {}), GuideState.done);
    expect(guideState(GuideStep.taxNotice, vFacts, const {}), GuideState.todo);
  });

  test('un ou deux mois de relevés comptent à moitié, une étape laissée de côté est réglée', () {
    const vFacts = GuideFacts(statementMonths: 1);
    final vSkipped = {GuideStep.pension};

    expect(guideState(GuideStep.statements, vFacts, const {}), GuideState.partial);
    expect(guideState(GuideStep.pension, vFacts, vSkipped), GuideState.skipped);
    expect(guideProgress(vFacts, vSkipped).settled, 1);
  });

  test('une étape faite ne passe pas pour laissée de côté', () {
    const vFacts = GuideFacts(loans: 2);

    expect(guideState(GuideStep.loans, vFacts, {GuideStep.loans}), GuideState.done);
  });

  test('les papiers d\'une personne : types rangés et mois de relevés distincts sur un an', () {
    Paper paper(
      String pId,
      String pFolder,
      PaperKind pKind,
      DateTime pPeriod, {
      bool pOld = false,
    }) => Paper(id: pId, folderId: pFolder, kind: pKind, period: pPeriod, archived: pOld);
    final vFacts = guidePaperFacts(
      [
        paper('a', 'f', PaperKind.bankStatement, DateTime(2026, 11)),
        paper('b', 'f', PaperKind.bankStatement, DateTime(2026, 11)),
        paper('c', 'f', PaperKind.bankStatement, DateTime(2026, 10)),
        paper('d', 'f', PaperKind.bankStatement, DateTime(2024, 1)),
        paper('e', 'f', PaperKind.payslip, DateTime(2026, 11), pOld: true),
        paper('g', 'autre', PaperKind.taxNotice, DateTime(2026)),
      ],
      'f',
      DateTime(2026, 12, 6),
    );

    expect(vFacts.statementMonths, 2);
    expect(vFacts.kinds, {PaperKind.bankStatement});
  });

  test('chaque étape mène à un écran', () {
    expect(guideTarget(GuideStep.loans), GuideTarget.loans);
    expect(guideTarget(GuideStep.holdings), GuideTarget.holdings);
    expect(guideTarget(GuideStep.payslip), GuideTarget.papers);
  });

  test('les objectifs ne gardent que leurs étapes, et le suivant saute ce qui est réglé', () {
    expect(guideSteps(GuideGoal.all), GuideStep.values);
    expect(guideSteps(GuideGoal.car), [GuideStep.car, GuideStep.homeInsurance]);
    const vFacts = GuideFacts(loans: 1, rentalUnits: 1, cars: 1);

    expect(guideState(GuideStep.rentalUnit, vFacts, const {}), GuideState.done);
    expect(guideState(GuideStep.car, vFacts, const {}), GuideState.done);
    expect(guideTarget(GuideStep.rentalUnit), GuideTarget.rental);
    expect(guideTarget(GuideStep.car), GuideTarget.car);
    expect(
      guideNext(GuideStep.taxNotice, vFacts, {GuideStep.payslip}, GuideGoal.tax),
      GuideStep.rentReceipt,
    );
    expect(
      guideNext(GuideStep.rentReceipt, vFacts, {GuideStep.homeInsurance}, GuideGoal.car),
      isNull,
    );
    expect(guideNext(GuideStep.pension, vFacts, const {}, GuideGoal.car), GuideStep.homeInsurance);
    expect(guideMissing(vFacts, {GuideStep.payslip}, GuideGoal.tax), [
      GuideStep.taxNotice,
      GuideStep.rentReceipt,
    ]);
    expect(guideProgress(vFacts, {GuideStep.payslip}, GuideGoal.tax), (settled: 3, total: 5));
  });
}
