import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/year_budget.dart';

JalonItem insurance({
  BillingPeriod pPeriod = BillingPeriod.yearly,
  int pCents = 60000,
  DateTime? pRenewal,
  bool pStopped = false,
}) => JalonItem(
  id: 'ins${pPeriod.name}$pCents',
  family: DueFamily.subscription,
  name: 'Assurance',
  stopped: pStopped,
  amountCents: pCents,
  period: pPeriod,
  renewal: pRenewal ?? DateTime(2026, 3, 15),
);

JalonItem boiler({int? pCost = 12000, int pEvery = 12}) => JalonItem(
  id: 'boiler$pCost$pEvery',
  family: DueFamily.upkeep,
  name: 'Chaudière',
  everyMonths: pEvery,
  history: [DoneEntry(date: DateTime(2025, 10, 10), costCents: pCost)],
);

void main() {
  test('un abonnement annuel donne une dépense, un trimestriel quatre, un mensuel aucune', () {
    final vYearly = bigExpensesOfYear([insurance()], 2026);
    final vQuarter = bigExpensesOfYear([insurance(pPeriod: BillingPeriod.quarterly)], 2026);
    final vMonthly = bigExpensesOfYear([insurance(pPeriod: BillingPeriod.monthly)], 2026);

    expect(vYearly.map((v) => v.date), [DateTime(2026, 3, 15)]);
    expect(vQuarter.map((v) => v.date.month), [3, 6, 9, 12]);
    expect(vMonthly, isEmpty);
  });

  test('la série se prolonge avant et après la date notée', () {
    final vLater = bigExpensesOfYear([insurance(pRenewal: DateTime(2024, 11, 2))], 2026);
    final vEarlier = bigExpensesOfYear([insurance(pRenewal: DateTime(2028, 5, 9))], 2026);

    expect(vLater.single.date, DateTime(2026, 11, 2));
    expect(vEarlier.single.date, DateTime(2026, 5, 9));
  });

  test('un petit montant, un abonnement arrêté ou une garantie ne comptent pas', () {
    expect(bigExpensesOfYear([insurance(pCents: 4999)], 2026), isEmpty);
    expect(bigExpensesOfYear([insurance(pStopped: true)], 2026), isEmpty);
    expect(
      bigExpensesOfYear([
        JalonItem(
          id: 'w',
          family: DueFamily.warranty,
          name: 'Garantie',
          purchased: DateTime(2026),
          warrantyMonths: 12,
        ),
      ], 2026),
      isEmpty,
    );
  });

  test('un entretien donne son coût moyen au rythme voulu, rien sans coût noté', () {
    final vExpenses = bigExpensesOfYear([boiler(), boiler(pCost: null, pEvery: 6)], 2026);

    expect(vExpenses, hasLength(1));
    expect(vExpenses.single.date, DateTime(2026, 10, 10));
    expect(vExpenses.single.cents, 12000);
    expect(bigExpensesOfYear([boiler(pEvery: 6)], 2026).map((v) => v.date.month), [4, 10]);
    expect(bigExpensesOfYear([boiler(pEvery: 0)], 2026), isEmpty);
  });

  test('les dépenses sont triées par date', () {
    final vExpenses = bigExpensesOfYear([boiler(), insurance()], 2026);

    expect(vExpenses.map((v) => v.name), ['Assurance', 'Chaudière']);
  });

  test('la provision divise le total par douze, et le reste à payer par les mois qui restent', () {
    final vExpenses = bigExpensesOfYear([boiler(), insurance()], 2026);

    final vNow = provisionFor(vExpenses, 2026, DateTime(2026, 7, 20, 10));

    expect(vNow.totalCents, 72000);
    expect(vNow.monthlyCents, 6000);
    expect(vNow.remainingCents, 12000);
    expect(vNow.monthsLeft, 6);
    expect(vNow.remainingMonthlyCents, 2000);
  });

  test('une année passée ne demande rien, une année à venir demande tout', () {
    final vExpenses = bigExpensesOfYear([insurance()], 2026);

    final vPast = provisionFor(vExpenses, 2026, DateTime(2027, 2, 1));
    final vFuture = provisionFor(vExpenses, 2026, DateTime(2025, 2, 1));

    expect(vPast.remainingCents, 0);
    expect(vPast.monthsLeft, 0);
    expect(vPast.remainingMonthlyCents, 0);
    expect(vFuture.remainingCents, 60000);
    expect(vFuture.monthsLeft, 12);
  });

  test('le dernier jour, la dépense du jour reste à payer', () {
    final vExpenses = bigExpensesOfYear([insurance()], 2026);

    expect(provisionFor(vExpenses, 2026, DateTime(2026, 3, 15, 23)).remainingCents, 60000);
    expect(provisionFor(vExpenses, 2026, DateTime(2026, 3, 16)).remainingCents, 0);
  });

  test('les totaux par mois sont douze, janvier en premier', () {
    final vTotals = monthTotals(bigExpensesOfYear([insurance(), boiler()], 2026));

    expect(vTotals, hasLength(12));
    expect(vTotals[2], 60000);
    expect(vTotals[9], 12000);
    expect(vTotals.fold<int>(0, (a, b) => a + b), 72000);
  });
  group('taxe foncière des logements loués', () {
    RentalExpense tax(int pYear, int pCents, {int pDay = 20}) => RentalExpense(
      id: 't$pYear',
      unitId: 'u',
      kind: RentalExpenseKind.propertyTax,
      amountCents: pCents,
      paidOn: DateTime(pYear, 10, pDay),
    );

    RentalData rental(List<RentalExpense> pExpenses) => RentalData(
      units: const [RentalUnit(id: 'u', name: 'Studio fictif')],
      expenses: pExpenses,
    );

    test('la taxe déjà payée compte à son jour', () {
      final vExpenses = bigExpensesOfYear(
        const [],
        2026,
        pRental: rental([tax(2025, 90000), tax(2026, 95000)]),
      );

      expect(vExpenses.single.cents, 95000);
      expect(vExpenses.single.date, DateTime(2026, 10, 20));
      expect(vExpenses.single.propertyTaxUnit, 'Studio fictif');
      expect(vExpenses.single.name, 'Studio fictif');
    });

    test('sans taxe payée, celle de l\'an dernier est prévue le 15 octobre', () {
      final vExpenses = bigExpensesOfYear(const [], 2026, pRental: rental([tax(2025, 90000)]));

      expect(vExpenses.single.cents, 90000);
      expect(vExpenses.single.date, DateTime(2026, 10, 15));
    });

    test('sans taxe connue ni logement, rien n\'est ajouté', () {
      expect(bigExpensesOfYear(const [], 2026, pRental: rental(const [])), isEmpty);
      expect(bigExpensesOfYear(const [], 2026, pRental: const RentalData()), isEmpty);
      expect(bigExpensesOfYear(const [], 2026), isEmpty);
    });

    test('elle se mêle aux autres dépenses, triées par date', () {
      final vExpenses = bigExpensesOfYear(
        [insurance()],
        2026,
        pRental: rental([tax(2025, 90000)]),
      );

      expect(vExpenses, hasLength(2));
      expect(vExpenses.last.cents, 90000);
    });
  });
  test('l\'acompte du prélèvement à la source compte douze fois, le 15', () {
    final vExpenses = bigExpensesOfYear(const [], 2026, pInstallmentCents: 8000);

    expect(vExpenses, hasLength(12));
    expect(vExpenses.every((v) => v.installment && v.date.day == 15), isTrue);
    expect(provisionFor(vExpenses, 2026, DateTime(2026, 7, 10)).totalCents, 96000);
    expect(provisionFor(vExpenses, 2026, DateTime(2026, 7, 10)).monthlyCents, 8000);
    expect(bigExpensesOfYear(const [], 2026), isEmpty);
    expect(installmentExpenses(0, 2026), isEmpty);
  });
}
