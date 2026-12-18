import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/year_review.dart';

void main() {
  final vNow = DateTime(2026, 12, 19);

  final vUpkeep = JalonItem(
    id: 'u',
    family: DueFamily.upkeep,
    name: 'Vidange',
    group: 'Citadine',
    history: [
      DoneEntry(date: DateTime(2026, 3, 1), costCents: 8000, km: 50000),
      DoneEntry(date: DateTime(2026, 9, 1)),
      DoneEntry(date: DateTime(2025, 3, 1), costCents: 7000),
    ],
  );
  final vOther = JalonItem(
    id: 'v',
    family: DueFamily.upkeep,
    name: 'Détartrage',
    history: [DoneEntry(date: DateTime(2026, 5, 2), costCents: 12000)],
  );
  final vSub = JalonItem(
    id: 's',
    family: DueFamily.subscription,
    name: 'Box',
    amountCents: 2000,
    period: BillingPeriod.monthly,
    priceChanges: [
      PriceChange(date: DateTime(2026, 6, 1), fromCents: 1500, toCents: 2000),
      PriceChange(date: DateTime(2025, 6, 1), fromCents: 1000, toCents: 1500),
    ],
  );

  test('le bilan compte les passages, la dépense par groupe et les prix de l\'année', () {
    final vReview = buildYearReview([vUpkeep, vOther, vSub], 2026, vNow);

    expect(vReview.doneCount, 3);
    expect(vReview.upkeepSpentCents, 20000);
    expect(vReview.upkeepByGroup.keys.toList(), ['', 'Citadine']);
    expect(vReview.upkeepByGroup[''], 12000);
    expect(vReview.subscriptionsYearlyCents, 24000);
    expect(vReview.priceChanges.single.name, 'Box');
    expect(vReview.priceChanges.single.deltaCents, 500);
    expect(vReview.isEmpty, isFalse);
  });

  test('une année sans rien est vide', () {
    expect(buildYearReview(const [], 2026, vNow).isEmpty, isTrue);
    expect(buildYearReview([vUpkeep], 2024, vNow).doneCount, 0);
  });
}
