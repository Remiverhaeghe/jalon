import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_copro.dart';

void main() {
  final vNow = DateTime(2026, 12, 6);
  final vCall = CoproCall(
    id: 'a',
    unitId: 'v',
    dueOn: DateTime(2026, 10, 1),
    amountCents: 45000,
    label: '4e trimestre',
  );
  const vUnits = RentalData(
    units: [RentalUnit(id: 'v', name: 'Studio fictif')],
  );

  test('un appel non payé dont la date est passée est en retard', () {
    expect(vCall.isLate(vNow), isTrue);
    expect(vCall.copyWith(paidOn: DateTime(2026, 10, 5)).isLate(vNow), isFalse);
    expect(
      CoproCall(id: 'b', unitId: 'v', dueOn: DateTime(2027, 1, 1), amountCents: 1).isLate(vNow),
      isFalse,
    );
  });

  test('un appel payé crée la charge de copropriété, et la retire quand il ne l\'est plus', () {
    final vPaid = vUnits.withCoproCall(vCall.copyWith(paidOn: DateTime(2026, 10, 5)));

    final vExpense = vPaid.expenses.single;
    expect(vExpense.kind, RentalExpenseKind.coproProvision);
    expect(vExpense.amountCents, 45000);
    expect(vExpense.paidOn, DateTime(2026, 10, 5));
    expect(vPaid.coproCallsOf('v').single.isPaid, isTrue);

    final vBack = vPaid.withCoproCall(vCall.copyWith(clearPaid: true));
    expect(vBack.expenses, isEmpty);
    expect(vBack.coproCalls.single.isPaid, isFalse);
  });

  test('supprimer un appel retire sa charge, supprimer le logement retire tout', () {
    final vPaid = vUnits.withCoproCall(vCall.copyWith(paidOn: DateTime(2026, 10, 5)));

    expect(vPaid.withoutCoproCall('a').expenses, isEmpty);
    expect(vPaid.withoutCoproCall('a').coproCalls, isEmpty);

    final vAll = vPaid.withCoproMeeting(
      CoproMeeting(id: 'm', unitId: 'v', date: DateTime(2027, 5, 20)),
    );
    final vGone = vAll.withoutUnit('v');
    expect(vGone.coproCalls, isEmpty);
    expect(vGone.coproMeetings, isEmpty);
  });

  test('les appels se rangent du plus ancien au plus récent, les assemblées du plus récent', () {
    final vData = vUnits
        .withCoproCall(vCall)
        .withCoproCall(
          CoproCall(id: 'c', unitId: 'v', dueOn: DateTime(2026, 7, 1), amountCents: 40000),
        )
        .withCoproMeeting(CoproMeeting(id: 'm1', unitId: 'v', date: DateTime(2026, 5, 1)))
        .withCoproMeeting(CoproMeeting(id: 'm2', unitId: 'v', date: DateTime(2027, 5, 1)));

    expect(vData.coproCallsOf('v').map((pCall) => pCall.id), ['c', 'a']);
    expect(vData.coproMeetingsOf('v').map((pOne) => pOne.id), ['m2', 'm1']);
    expect(vData.withoutCoproMeeting('m1').coproMeetings.single.id, 'm2');
    expect(nextMeeting(vData.coproMeetings, vNow)?.id, 'm2');
    expect(nextMeeting(const [], vNow), isNull);
    expect(coproYearTotal(vData.coproCalls, 2026), 85000);
    expect(coproYearTotal(vData.coproCalls, 2025), 0);
  });

  test('tout passe par le JSON, une entrée abîmée est écartée', () {
    final vData = vUnits
        .withCoproCall(vCall.copyWith(paidOn: DateTime(2026, 10, 5)))
        .withCoproMeeting(
          CoproMeeting(id: 'm', unitId: 'v', date: DateTime(2027, 5, 1), note: 'Toiture votée'),
        );

    final vBack = RentalData.fromJson(vData.toJson());

    expect(vBack.coproCalls.single.label, '4e trimestre');
    expect(vBack.coproCalls.single.paidOn, DateTime(2026, 10, 5));
    expect(vBack.coproMeetings.single.note, 'Toiture votée');
    expect(CoproCall.fromJson('x'), isNull);
    expect(CoproCall.fromJson(const {'id': 'a', 'unit': 'v'}), isNull);
    expect(CoproMeeting.fromJson(7), isNull);
    expect(CoproMeeting.fromJson(const {'id': 'a', 'unit': 'v'}), isNull);
  });
}
