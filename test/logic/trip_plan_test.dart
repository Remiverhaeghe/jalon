import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/trip_plan.dart';
import 'package:jalon/logic/trips.dart';

Trip _trip(List<TripExpense> pExpenses, {List<String> pWho = const ['', 'lea', 'max']}) => Trip(
  id: 't',
  destination: 'Rome',
  start: DateTime(2027, 5, 1),
  end: DateTime(2027, 5, 8),
  travellers: pWho,
  expenses: pExpenses,
);

void main() {
  test('la zone se lit dans la destination', () {
    expect(tripZoneOf('Voyage en Italie'), TripZone.europe);
    expect(tripZoneOf('Week-end à Paris'), TripZone.france);
    expect(tripZoneOf('Tokyo'), TripZone.world);
    expect(tripZoneOf('  '), TripZone.world);
  });

  test('la liste de préparation suit la zone', () {
    expect(tripChecksFor(TripZone.france), isNot(contains(TripCheck.bankCard)));
    expect(tripChecksFor(TripZone.europe), contains(TripCheck.bankCard));
    expect(tripChecksFor(TripZone.europe), isNot(contains(TripCheck.vaccines)));
    expect(tripChecksFor(TripZone.world), containsAll([TripCheck.vaccines, TripCheck.adapter]));
    expect(tripChecksFor(TripZone.france), contains(TripCheck.visa));
  });

  test('le total dépensé et ce qui reste à payer', () {
    final vTrip = _trip([
      const TripExpense(id: 'a', label: 'Vols', cents: 30000),
      const TripExpense(id: 'b', label: 'Hôtel', cents: 20000, planned: true),
    ]);

    expect(tripSpentCents(vTrip), 30000);
    expect(tripToPayCents(vTrip), 20000);
  });

  test('les soldes se compensent et le partage solde les comptes', () {
    final vTrip = _trip([
      const TripExpense(id: 'a', label: 'Vols', cents: 30000, paidBy: 'lea'),
      const TripExpense(id: 'b', label: 'Repas', cents: 10001),
    ]);
    final vBalances = tripBalances(vTrip);

    expect(vBalances.values.fold(0, (pSum, pOne) => pSum + pOne), 0);
    expect(vBalances['lea'], 30000 - 10000 - 3334);
    final vTransfers = tripSettlements(vTrip);
    expect(vTransfers.every((pOne) => pOne.to == 'lea' || pOne.to == ''), isTrue);
    final vPaid = {for (final vId in vTrip.travellers) vId: 0};
    for (final vOne in vTransfers) {
      vPaid[vOne.from] = vPaid[vOne.from]! - vOne.cents;
      vPaid[vOne.to] = vPaid[vOne.to]! + vOne.cents;
    }
    expect(vPaid, vBalances);
  });

  test('un payeur inconnu compte pour le premier voyageur, sans dépense rien à rembourser', () {
    final vTrip = _trip([const TripExpense(id: 'a', label: 'Taxi', cents: 900, paidBy: 'zz')]);

    expect(tripBalances(vTrip)[''], 600);
    expect(tripSettlements(_trip(const [])), isEmpty);
  });

  test('une dépense s\'écrit et se relit, une ligne invalide est écartée', () {
    const vOne = TripExpense(id: 'a', label: 'Musée', cents: 1500, paidBy: 'max', planned: true);
    final vBack = TripExpense.fromJson(vOne.toJson())!;

    expect(vBack.label, 'Musée');
    expect(vBack.planned, isTrue);
    expect(TripExpense.fromJson({'id': 'x', 'label': 'a', 'cents': 0}), isNull);
    expect(TripExpense.fromJson('non'), isNull);
    final vTrip = Trip.fromJson(_trip([vOne]).toJson())!;
    expect(vTrip.expenses.single.id, 'a');
  });

  test('un remboursement fait réduit ce qui reste à rendre, et se relit', () {
    final vBase = _trip(
      [const TripExpense(id: 'a', label: 'Vols', cents: 30000, paidBy: 'lea')],
      pWho: const ['', 'lea'],
    );
    final vBefore = tripSettlements(vBase).single;

    expect(vBefore.from, '');
    expect(vBefore.cents, 15000);

    final vPaid = vBase.copyWith(
      repayments: [TripRepayment(from: '', to: 'lea', cents: vBefore.cents)],
    );

    expect(tripSettlements(vPaid), isEmpty);
    expect(Trip.fromJson(vPaid.toJson())!.repayments.single.cents, 15000);
    expect(TripRepayment.fromJson({'from': 'a', 'to': 'b', 'cents': 0}), isNull);
    expect(TripRepayment.fromJson(3), isNull);
    final vUnknown = vBase.copyWith(
      repayments: [const TripRepayment(from: 'zz', to: 'lea', cents: 500)],
    );

    expect(tripSettlements(vUnknown).single.cents, 15000);
  });

  test('une dépense en devise se convertit au taux saisi et garde son montant d\'origine', () {
    expect(parseRate('1,08'), 1.08);
    expect(parseRate('0'), isNull);
    expect(parseRate('abc'), isNull);
    expect(convertToCents(10000, 1.08), 10800);

    const vOne = TripExpense(
      id: 'a',
      label: 'Hôtel',
      cents: 10800,
      currency: 'USD',
      foreignCents: 10000,
    );
    final vBack = TripExpense.fromJson(vOne.toJson())!;

    expect(vBack.currency, 'USD');
    expect(vBack.foreignCents, 10000);
    expect(vOne.copyWith(label: 'Autre').currency, 'USD');
  });
}
