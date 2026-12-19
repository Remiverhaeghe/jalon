import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/health_claims.dart';

void main() {
  HealthClaim claim(String pId, DateTime pDate, int pPaid, {int? pRefunded, String pWho = ''}) =>
      HealthClaim(
        id: pId,
        label: 'Soin $pId',
        date: pDate,
        paidCents: pPaid,
        who: pWho,
        refundedCents: pRefunded,
      );

  final vNow = DateTime(2026, 12, 19, 10);

  test('reste à charge : null en attente, jamais négatif', () {
    expect(claim('a', DateTime(2026, 5, 1), 5000).outOfPocketCents, isNull);
    expect(claim('a', DateTime(2026, 5, 1), 5000).isPending, isTrue);
    expect(claim('a', DateTime(2026, 5, 1), 5000, pRefunded: 3500).outOfPocketCents, 1500);
    expect(claim('a', DateTime(2026, 5, 1), 5000, pRefunded: 6000).outOfPocketCents, 0);
    expect(claim('a', DateTime(2026, 5, 1), 5000).withRefund(5000).outOfPocketCents, 0);
  });

  test('en retard : en attente depuis plus de 30 jours, du plus ancien au plus récent', () {
    final vLate = lateClaims([
      claim('recent', DateTime(2026, 12, 1), 100),
      claim('limite', DateTime(2026, 11, 19), 100),
      claim('vieux', DateTime(2026, 9, 1), 100),
      claim('moyen', DateTime(2026, 11, 1), 100),
      claim('rembourse', DateTime(2026, 8, 1), 100, pRefunded: 100),
    ], vNow);

    expect(vLate.map((v) => v.id), ['vieux', 'moyen']);
  });

  test('totaux de l\'année', () {
    final vTotals = claimTotals([
      claim('a', DateTime(2026, 2, 1), 5000, pRefunded: 3500),
      claim('b', DateTime(2026, 3, 1), 2000),
      claim('c', DateTime(2025, 3, 1), 9999, pRefunded: 1),
    ], 2026);

    expect(vTotals.paid, 7000);
    expect(vTotals.refunded, 3500);
    expect(vTotals.outOfPocket, 1500);
    expect(vTotals.pending, 2000);
  });

  test('JSON : aller-retour, entrées abîmées ignorées', () {
    final vClaims = [claim('a', DateTime(2026, 2, 1), 5000, pRefunded: 3500, pWho: 'Léa')];
    final vBack = claimsFromJson(claimsToJson(vClaims));

    expect(vBack.single.who, 'Léa');
    expect(vBack.single.refundedCents, 3500);
    expect(vBack.single.date, DateTime(2026, 2, 1));
    expect(
      claimsFromJson([
        'x',
        {'id': 'a', 'label': 'x', 'date': '2026-01-01', 'paid': -1},
        {'id': 'b', 'label': 'x', 'date': '2026-01-01', 'paid': 100, 'refunded': -5},
      ]).single.refundedCents,
      isNull,
    );
    expect(claimsFromJson('pas une liste'), isEmpty);
  });
}
