import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/month_summary.dart';

import '../support/fakes.dart';

DueEvent _event(DateTime pDate, String pId, {DueKind pKind = DueKind.renewal}) => DueEvent(
  item: sampleSubscription(pId: pId),
  kind: pKind,
  date: pDate,
);

void main() {
  test('seules les échéances du mois comptent, triées, avec le total des renouvellements', () {
    final vSummary = monthSummary([
      _event(DateTime(2026, 12, 20), 'b'),
      _event(DateTime(2026, 12, 3), 'a'),
      _event(DateTime(2026, 12, 9), 'n', pKind: DueKind.notice),
      _event(DateTime(2027, 1, 2), 'x'),
      _event(DateTime(2025, 12, 2), 'y'),
    ], DateTime(2026, 12, 6));

    expect(vSummary.events.map((pEvent) => pEvent.item.id), ['a', 'n', 'b']);
    expect(vSummary.paymentsCents, 2 * 1399);
    expect(vSummary.isEmpty, isFalse);
  });

  test('un mois sans échéance est vide', () {
    expect(monthSummary(const [], DateTime(2026, 12)).isEmpty, isTrue);
  });
}
