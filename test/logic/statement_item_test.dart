import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/statement_item.dart';
import 'package:jalon/logic/statement_recurring.dart';
import 'package:jalon/logic/statement_categories.dart';

DetectedSubscription _found(String pKey) => DetectedSubscription(
  key: pKey,
  label: pKey.toUpperCase(),
  cents: 1349,
  period: BillingPeriod.monthly,
  count: 4,
  last: DateTime(2026, 11, 5),
  next: DateTime(2026, 12, 5),
  category: StatementCategory.leisure,
);

void main() {
  test('abonnement créé depuis un paiement repéré', () {
    final vItem = itemFromDetected(_found('streaming test'), 'a1');

    expect(vItem.id, 'a1');
    expect(vItem.name, 'Streaming test');
    expect(vItem.family, DueFamily.subscription);
    expect(vItem.amountCents, 1349);
    expect(vItem.period, BillingPeriod.monthly);
    expect(vItem.renewal, DateTime(2026, 12, 5));
  });

  test('déjà suivi quand les mots du nom se retrouvent', () {
    const vTracked = JalonItem(
      id: 'x',
      family: DueFamily.subscription,
      name: 'Streaming',
    );
    const vOther = JalonItem(id: 'y', family: DueFamily.subscription, name: 'Fibre');
    const vUpkeep = JalonItem(id: 'z', family: DueFamily.upkeep, name: 'Streaming');

    expect(isTracked(_found('streaming test'), [vTracked]), isTrue);
    expect(isTracked(_found('streaming test'), [vOther]), isFalse);
    expect(isTracked(_found('streaming test'), [vUpkeep]), isFalse);
    expect(isTracked(_found('a b'), [vTracked]), isFalse);
  });

  test('nom vide', () {
    expect(nameFromKey(''), '');
  });
}
