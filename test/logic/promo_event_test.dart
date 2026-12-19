import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';

JalonItem _box({DateTime? until, int? next}) => JalonItem(
  id: 'b',
  family: DueFamily.subscription,
  name: 'Box',
  amountCents: 1999,
  period: BillingPeriod.monthly,
  renewal: DateTime(2027, 1, 5),
  promoUntil: until,
  promoNextCents: next,
);

void main() {
  final vNow = DateTime(2026, 12, 19);

  test('la fin d\'une promotion en cours est une échéance', () {
    final vEvents = dueEvents([_box(until: DateTime(2027, 2, 1), next: 2999)], vNow);

    expect(vEvents.map((pEvent) => pEvent.kind), [DueKind.renewal, DueKind.promoEnd]);
    expect(vEvents.last.date, DateTime(2027, 2, 1));
  });

  test('sans prix d\'après ou promotion finie, rien n\'est ajouté', () {
    expect(dueEvents([_box(until: DateTime(2027, 2, 1))], vNow).length, 1);
    expect(dueEvents([_box(until: DateTime(2026, 12, 1), next: 2999)], vNow).length, 1);
  });
}
