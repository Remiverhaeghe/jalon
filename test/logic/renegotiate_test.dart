import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/renegotiate.dart';

final _now = DateTime(2026, 12, 20);

JalonItem _sub(
  String pId, {
  int pAmount = 3000,
  BillingPeriod pPeriod = BillingPeriod.monthly,
  List<PriceChange> pChanges = const [],
  DateTime? pPromoUntil,
  int? pPromoNext,
  bool pStopped = false,
}) => JalonItem(
  id: pId,
  family: DueFamily.subscription,
  name: 'Contrat $pId',
  amountCents: pAmount,
  period: pPeriod,
  priceChanges: pChanges,
  promoUntil: pPromoUntil,
  promoNextCents: pPromoNext,
  stopped: pStopped,
);

void main() {
  test('un prix qui a monté depuis le début donne un gain annuel', () {
    final vLeads = renegotiateLeads([
      _sub(
        'a',
        pAmount: 3000,
        pChanges: [
          PriceChange(date: DateTime(2025, 3), fromCents: 2000, toCents: 2500),
          PriceChange(date: DateTime(2026, 3), fromCents: 2500, toCents: 3000),
        ],
      ),
    ], _now);

    expect(vLeads.single.riseYearlyCents, 12000);
    expect(vLeads.single.promoYearlyCents, 0);
    expect(vLeads.single.yearlyCents, 12000);
  });

  test('une promotion qui finit bientôt compte, pas une promotion lointaine ni passée', () {
    final vSoon = renegotiateLeads([
      _sub('a', pPromoUntil: DateTime(2027, 2, 1), pPromoNext: 4000),
    ], _now);

    expect(vSoon.single.promoYearlyCents, 12000);
    expect(
      renegotiateLeads([_sub('a', pPromoUntil: DateTime(2027, 9, 1), pPromoNext: 4000)], _now),
      isEmpty,
    );
    expect(
      renegotiateLeads([_sub('a', pPromoUntil: DateTime(2026, 11, 1), pPromoNext: 4000)], _now),
      isEmpty,
    );
  });

  test('le rythme annuel ou trimestriel ramène le gain à l\'année', () {
    final vLeads = renegotiateLeads([
      _sub(
        'a',
        pAmount: 12000,
        pPeriod: BillingPeriod.yearly,
        pChanges: [PriceChange(date: DateTime(2026, 1), fromCents: 10000, toCents: 12000)],
      ),
      _sub(
        'b',
        pAmount: 6000,
        pPeriod: BillingPeriod.quarterly,
        pChanges: [PriceChange(date: DateTime(2026, 1), fromCents: 5000, toCents: 6000)],
      ),
    ], _now);

    expect(vLeads.map((pOne) => pOne.item.id), ['b', 'a']);
    expect(vLeads.first.yearlyCents, 4000);
    expect(vLeads.last.yearlyCents, 2000);
  });

  test('ignore les petits gains, les baisses, les arrêtés et ce qui n\'est pas un abonnement', () {
    final vSmall = _sub(
      'a',
      pAmount: 2050,
      pChanges: [PriceChange(date: DateTime(2026, 1), fromCents: 2000, toCents: 2050)],
    );
    final vDrop = _sub(
      'b',
      pAmount: 1500,
      pChanges: [PriceChange(date: DateTime(2026, 1), fromCents: 2000, toCents: 1500)],
    );
    final vStopped = _sub(
      'c',
      pAmount: 3000,
      pChanges: [PriceChange(date: DateTime(2026, 1), fromCents: 2000, toCents: 3000)],
      pStopped: true,
    );
    const vUpkeep = JalonItem(id: 'd', family: DueFamily.upkeep, name: 'Chaudière test');
    const vNoAmount = JalonItem(id: 'e', family: DueFamily.subscription, name: 'Sans prix');

    expect(renegotiateLeads([vSmall, vDrop, vStopped, vUpkeep, vNoAmount], _now), isEmpty);
  });
}
