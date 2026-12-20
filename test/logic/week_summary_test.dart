import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/week_summary.dart';

import '../support/fakes.dart';

DueEvent _event(DateTime pDate, {DueKind pKind = DueKind.renewal, String pId = 'a'}) => DueEvent(
  item: sampleSubscription(pId: pId),
  kind: pKind,
  date: pDate,
);

void main() {
  test('seules les échéances des sept jours comptent, avec les paiements d\'abonnement', () {
    final vSummary = weekSummary([
      _event(DateTime(2026, 12, 5), pId: 'late'),
      _event(DateTime(2026, 12, 6), pId: 'today'),
      _event(DateTime(2026, 12, 9), pKind: DueKind.notice, pId: 'notice'),
      _event(DateTime(2026, 12, 12), pId: 'last'),
      _event(DateTime(2026, 12, 13), pId: 'far'),
    ], fixedNow);

    expect(vSummary.count, 3);
    expect(vSummary.paymentsCents, 2 * 1399);
    expect(vSummary.first!.item.id, 'today');
    expect(vSummary.isEmpty, isFalse);
  });

  test('une semaine sans échéance est vide', () {
    final vSummary = weekSummary([_event(DateTime(2027))], fixedNow);

    expect(vSummary.isEmpty, isTrue);
    expect(vSummary.first, isNull);
    expect(vSummary.paymentsCents, 0);
  });
}
