import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/promo.dart';

JalonItem promoItem({DateTime? pUntil, int? pNext = 2999, bool pStopped = false}) => JalonItem(
  id: 'a',
  family: DueFamily.subscription,
  name: 'Box',
  amountCents: 1999,
  period: BillingPeriod.monthly,
  promoUntil: pUntil,
  promoNextCents: pNext,
  stopped: pStopped,
);

void main() {
  final vNow = DateTime(2026, 12, 18, 10);

  test('promotion en cours : jours restants, jusqu\'au dernier jour compris', () {
    expect(promoDaysLeft(promoItem(pUntil: DateTime(2026, 12, 18)), vNow), 0);
    expect(promoDaysLeft(promoItem(pUntil: DateTime(2026, 12, 28)), vNow), 10);
    expect(promoDaysLeft(promoItem(), vNow), isNull);
    expect(hasPromo(promoItem(pUntil: DateTime(2026, 12, 28), pNext: null)), isFalse);
  });

  test('promotion finie : le nouveau prix s\'applique et le changement est noté', () {
    final vApplied = promoApplied(promoItem(pUntil: DateTime(2026, 12, 17)), vNow)!;

    expect(vApplied.amountCents, 2999);
    expect(vApplied.promoUntil, isNull);
    expect(vApplied.promoNextCents, isNull);
    expect(vApplied.priceChanges.single.date, DateTime(2026, 12, 18));
    expect(vApplied.priceChanges.single.deltaCents, 1000);
  });

  test('rien à appliquer avant la fin, sans promotion ou sans prix', () {
    expect(promoApplied(promoItem(pUntil: DateTime(2026, 12, 18)), vNow), isNull);
    expect(promoApplied(promoItem(), vNow), isNull);
    final vNoAmount = JalonItem(
      id: 'b',
      family: DueFamily.subscription,
      name: 'X',
      promoUntil: DateTime(2026, 12, 1),
      promoNextCents: 500,
    );
    expect(promoApplied(vNoAmount, vNow), isNull);
  });

  test('même prix après la promotion : pas de changement noté', () {
    final vApplied = promoApplied(promoItem(pUntil: DateTime(2026, 12, 1), pNext: 1999), vNow)!;

    expect(vApplied.priceChanges, isEmpty);
    expect(vApplied.promoUntil, isNull);
  });

  test('promotions qui finissent bientôt, du plus proche au plus lointain', () {
    final vList = promoEnding([
      promoItem(pUntil: DateTime(2027, 1, 10)),
      JalonItem(
        id: 'c',
        family: DueFamily.subscription,
        name: 'Proche',
        promoUntil: DateTime(2026, 12, 20),
        promoNextCents: 100,
      ),
      promoItem(pUntil: DateTime(2027, 6, 1)),
      promoItem(pUntil: DateTime(2027, 1, 1), pStopped: true),
      promoItem(pUntil: DateTime(2026, 12, 1)),
    ], vNow);

    expect(vList.map((v) => v.id), ['c', 'a']);
  });

  test('la promotion passe par le JSON', () {
    final vBack = JalonItem.fromJson(promoItem(pUntil: DateTime(2027, 1, 10)).toJson())!;

    expect(vBack.promoUntil, DateTime(2027, 1, 10));
    expect(vBack.promoNextCents, 2999);
  });
}
