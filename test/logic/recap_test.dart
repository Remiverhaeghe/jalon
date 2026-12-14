import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/recap.dart';

void main() {
  final vNow = DateTime(2026, 12, 6);
  final vItems = [
    JalonItem(
      id: 'a',
      family: DueFamily.subscription,
      name: 'Streaming',
      amountCents: 1200,
      period: BillingPeriod.monthly,
      renewal: DateTime(2026, 12, 20),
    ),
    const JalonItem(
      id: 'b',
      family: DueFamily.subscription,
      name: 'Ancien',
      amountCents: 500,
      period: BillingPeriod.monthly,
      stopped: true,
    ),
  ];

  test('coûts, économies et échéances', () {
    final vRecap = buildRecap(vItems, vNow);

    expect(vRecap.monthlyCents, 1200);
    expect(vRecap.yearlyCents, 14400);
    expect(vRecap.savedYearlyCents, 6000);
    expect(vRecap.next.single.item.name, 'Streaming');
  });

  test('le nombre d\'échéances est limité', () {
    final vMany = [
      for (var vIndex = 0; vIndex < 12; vIndex++)
        JalonItem(
          id: '$vIndex',
          family: DueFamily.subscription,
          name: 'A$vIndex',
          amountCents: 100,
          period: BillingPeriod.monthly,
          renewal: DateTime(2026, 12, 10 + vIndex),
        ),
    ];

    expect(buildRecap(vMany, vNow, pNext: 3).next.length, 3);
  });
}
