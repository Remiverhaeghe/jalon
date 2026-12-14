import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/renegotiate.dart';

JalonItem sub(
  String pId, {
  int cents = 1000,
  BillingPeriod period = BillingPeriod.monthly,
  DateTime? renewal,
  List<PriceChange> changes = const [],
  bool stopped = false,
}) => JalonItem(
  id: pId,
  family: DueFamily.subscription,
  name: 'Contrat $pId',
  amountCents: cents,
  period: period,
  renewal: renewal,
  priceChanges: changes,
  stopped: stopped,
);

void main() {
  final vNow = DateTime(2026, 12, 6);

  test('une hausse de moins d\'un an ressort avec son effet sur l\'année', () {
    final vFound = renegotiationCandidates([
      sub('a', changes: [PriceChange(date: DateTime(2026, 6, 1), fromCents: 1000, toCents: 1200)]),
    ], vNow);

    expect(vFound.single.reasons, [RenegotiateReason.recentRise]);
    expect(vFound.single.riseYearlyCents, 2400);
  });

  test('une hausse ancienne ou une baisse ne comptent pas', () {
    final vFound = renegotiationCandidates([
      sub('a', changes: [PriceChange(date: DateTime(2024, 6, 1), fromCents: 1000, toCents: 1200)]),
      sub('b', changes: [PriceChange(date: DateTime(2026, 6, 1), fromCents: 1200, toCents: 1000)]),
    ], vNow);

    expect(vFound, isEmpty);
  });

  test('un renouvellement proche ou un coût élevé ressortent, les arrêtés jamais', () {
    final vFound = renegotiationCandidates([
      sub('soon', renewal: DateTime(2027, 1, 20)),
      sub('far', renewal: DateTime(2027, 9, 1)),
      sub('big', cents: 40000, period: BillingPeriod.yearly),
      sub('off', cents: 40000, period: BillingPeriod.yearly, stopped: true),
    ], vNow);

    expect(vFound.map((pOne) => pOne.item.id), ['big', 'soon']);
    expect(vFound.first.reasons, [RenegotiateReason.costly]);
    expect(vFound.last.reasons, [RenegotiateReason.renewalSoon]);
  });

  test('les plus de raisons passent d\'abord, puis le plus cher', () {
    final vFound = renegotiationCandidates([
      sub('cher', cents: 50000, period: BillingPeriod.yearly),
      sub(
        'double',
        cents: 40000,
        period: BillingPeriod.yearly,
        renewal: DateTime(2027, 1, 20),
      ),
    ], vNow);

    expect(vFound.map((pOne) => pOne.item.id), ['double', 'cher']);
  });
}
