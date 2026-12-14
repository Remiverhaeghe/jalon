import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/cost_ranking.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';

JalonItem sub(
  String pId,
  int pCents, {
  BillingPeriod period = BillingPeriod.monthly,
  bool stopped = false,
  DateTime? pausedUntil,
}) => JalonItem(
  id: pId,
  family: DueFamily.subscription,
  name: 'Contrat $pId',
  amountCents: pCents,
  period: period,
  stopped: stopped,
  pausedUntil: pausedUntil,
);

void main() {
  final vNow = DateTime(2026, 12, 6);

  test('les contrats se rangent du plus cher au moins cher par an', () {
    final vRows = costRanking([
      sub('petit', 500),
      sub('annuel', 20000, period: BillingPeriod.yearly),
      sub('mensuel', 1500),
    ], vNow);

    expect([for (final vRow in vRows) vRow.item.id], ['annuel', 'mensuel', 'petit']);
    expect(vRows.first.yearlyCents, 20000);
    expect(vRows[1].yearlyCents, 18000);
    expect(vRows[1].monthlyCents, 1500);
  });

  test('résiliés, suspendus, sans montant et autres familles sont laissés de côté', () {
    final vRows = costRanking([
      sub('fini', 900, stopped: true),
      sub('pause', 900, pausedUntil: DateTime(2027, 1, 10)),
      const JalonItem(id: 'sans', family: DueFamily.subscription, name: 'Sans montant'),
      const JalonItem(id: 'entretien', family: DueFamily.upkeep, name: 'Entretien'),
      sub('ok', 900),
    ], vNow);

    expect(vRows.single.item.id, 'ok');
  });
}
