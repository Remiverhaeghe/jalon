import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/bank_fees.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/logic/subscription_overlap.dart';

JalonItem _sub(String pName, int pCents, BillingPeriod pPeriod, {bool pStopped = false}) =>
    JalonItem(
      id: pName,
      name: pName,
      family: DueFamily.subscription,
      amountCents: pCents,
      period: pPeriod,
      renewal: DateTime(2027, 3, 1),
      stopped: pStopped,
    );

void main() {
  final vNow = DateTime(2026, 12, 28);

  test('deux services du même genre se recoupent, l\'économie garde le plus cher', () {
    final vGroups = overlappingSubscriptions([
      _sub('Netflix', 1500, BillingPeriod.monthly),
      _sub('Disney+', 1000, BillingPeriod.monthly),
      _sub('Spotify', 1100, BillingPeriod.monthly),
      _sub('iCloud', 300, BillingPeriod.monthly),
      _sub('Dropbox', 12000, BillingPeriod.yearly),
      _sub('Canal+', 2000, BillingPeriod.monthly, pStopped: true),
    ], vNow);

    expect(vGroups.map((pOne) => pOne.kind), [OverlapKind.streaming, OverlapKind.storage]);
    expect(vGroups.first.items.map((pOne) => pOne.name), ['Netflix', 'Disney+']);
    expect(vGroups.first.savingYearlyCents, 12000);
    expect(vGroups.last.savingYearlyCents, 3600);
  });

  test('un seul service par genre ne donne rien', () {
    expect(overlappingSubscriptions([_sub('Spotify', 1100, BillingPeriod.monthly)], vNow), isEmpty);
  });

  test('les paiements trimestriels et annuels se lissent sur douze mois', () {
    expect(
      annualReserveMonthlyCents([
        _sub('Assurance', 24000, BillingPeriod.yearly),
        _sub('Eau', 6000, BillingPeriod.quarterly),
        _sub('Internet', 3000, BillingPeriod.monthly),
        _sub('Ancien', 12000, BillingPeriod.yearly, pStopped: true),
      ], vNow),
      4000,
    );
    expect(annualReserveMonthlyCents(const [], vNow), 0);
  });

  test('les frais bancaires comptent les sorties rangées en frais, pas les remboursements', () {
    final vResult = bankFees([
      StatementLine(date: DateTime(2026, 5, 3), label: 'COTISATION CARTE VISA', cents: -1800),
      StatementLine(date: DateTime(2026, 6, 3), label: 'AGIOS TRIMESTRE', cents: -450),
      StatementLine(date: DateTime(2026, 7, 3), label: 'COMMISSION D INTERVENTION', cents: 800),
      StatementLine(date: DateTime(2026, 7, 4), label: 'SUPERMARCHE', cents: -5000),
    ]);

    expect(vResult.totalCents, 2250);
    expect(vResult.count, 2);
    expect(vResult.biggestCents, 1800);
    expect(bankFees(const []).totalCents, 0);
  });

  test('les frais lus sur six mois de relevés sont ramenés à un an', () {
    final vLines = [
      StatementLine(date: DateTime(2026, 1, 3), label: 'COTISATION CARTE VISA', cents: -1800),
      StatementLine(date: DateTime(2026, 6, 20), label: 'SUPERMARCHE', cents: -900),
    ];

    expect(bankFeesPerYear(vLines), 3600);
    expect(bankFeesPerYear([vLines.last]), 0);
  });
}
