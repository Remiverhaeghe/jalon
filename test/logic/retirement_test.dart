import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/retirement.dart';

void main() {
  const vPlan = RetirementPlan(
    incomeCents: 300000,
    pensionCents: 150000,
    yearsLeft: 20,
    savedCents: 2000000,
  );

  test('l\'écart, le capital et le versement mensuel suivent le plan', () {
    final vOutlook = retirementOutlook(vPlan);

    expect(vOutlook.replacementPercent, 50);
    expect(vOutlook.gapCents, 75000);
    expect(vOutlook.capitalCents, 22500000);
    expect(vOutlook.monthlySavingCents, closeTo(66370, 2));
    expect(vOutlook.covered, isFalse);
  });

  test('à rendement nul, le manque est réparti sur les mois', () {
    final vOutlook = retirementOutlook(
      const RetirementPlan(
        incomeCents: 300000,
        pensionCents: 150000,
        yearsLeft: 20,
        savedCents: 2000000,
        rateBp: 0,
      ),
    );

    expect(vOutlook.monthlySavingCents, closeTo(85417, 2));
  });

  test('une pension qui suffit ne demande rien', () {
    final vOutlook = retirementOutlook(
      const RetirementPlan(incomeCents: 200000, pensionCents: 160000, yearsLeft: 10),
    );

    expect(vOutlook.covered, isTrue);
    expect(vOutlook.gapCents, 0);
    expect(vOutlook.monthlySavingCents, 0);
    expect(replacementLight(vOutlook, 75), ReplacementLight.good);
  });

  test('sans année restante, tout le manque est à verser d\'un coup', () {
    final vOutlook = retirementOutlook(
      const RetirementPlan(incomeCents: 300000, pensionCents: 150000, yearsLeft: 0),
    );

    expect(vOutlook.monthlySavingCents, vOutlook.capitalCents);
  });

  test('un revenu nul ne divise pas par zéro, et le feu suit la couverture', () {
    expect(
      retirementOutlook(const RetirementPlan(incomeCents: 0, pensionCents: 0, yearsLeft: 5))
          .replacementPercent,
      0,
    );
    expect(replacementLight(retirementOutlook(vPlan), 75), ReplacementLight.watch);
    expect(
      replacementLight(
        retirementOutlook(
          const RetirementPlan(incomeCents: 300000, pensionCents: 60000, yearsLeft: 20),
        ),
        75,
      ),
      ReplacementLight.bad,
    );
  });

  test('le plan se range en JSON et un JSON abîmé est écarté', () {
    final vBack = RetirementPlan.fromJson(vPlan.toJson())!;

    expect(vBack.savedCents, 2000000);
    expect(vBack.targetPercent, 75);
    expect(RetirementPlan.fromJson(null), isNull);
    expect(RetirementPlan.fromJson({'income': 'x'}), isNull);
    expect(
      RetirementPlan.fromJson({'income': 1, 'pension': 1, 'years': 1})!.rateBp,
      200,
    );
  });
}
