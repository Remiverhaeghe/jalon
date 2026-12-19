import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/cancel_simulation.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';

JalonItem sub(
  String pId, {
  int cents = 1000,
  BillingPeriod period = BillingPeriod.monthly,
  DateTime? renewal,
  int? notice,
  bool stopped = false,
  DueFamily family = DueFamily.subscription,
}) => JalonItem(
  id: pId,
  family: family,
  name: 'Contrat $pId',
  amountCents: cents,
  period: period,
  renewal: renewal,
  noticeDays: notice,
  stopped: stopped,
);

void main() {
  final vNow = DateTime(2026, 12, 19);

  test('seuls les abonnements en cours avec un montant sont proposés, les plus chers d\'abord', () {
    final vList = cancellable([
      sub('a', cents: 500),
      sub('b', cents: 2000),
      sub('c', stopped: true),
      sub('d', family: DueFamily.upkeep),
      sub('e', cents: 0),
    ]);

    expect(vList.map((pItem) => pItem.id), ['b', 'a']);
  });

  test('l\'économie additionne les montants annuels et se projette sur dix ans', () {
    final vSim = simulateCancel(
      [sub('a', cents: 1000), sub('b', cents: 12000, period: BillingPeriod.yearly)],
      {'a', 'b'},
      vNow,
    );

    expect(vSim.yearlyCents, 24000);
    expect(vSim.monthlyCents, 2000);
    expect(vSim.horizonCents, 240000);
    expect(vSim.rows.length, 2);
  });

  test('un abonnement non choisi ne compte pas', () {
    final vSim = simulateCancel([sub('a'), sub('b')], {'a'}, vNow);

    expect(vSim.rows.single.item.id, 'a');
    expect(vSim.yearlyCents, 12000);
  });

  test('le préavis tenu fixe l\'arrêt au prochain renouvellement', () {
    final vSim = simulateCancel(
      [sub('a', period: BillingPeriod.yearly, renewal: DateTime(2027, 3, 1), notice: 60)],
      {'a'},
      vNow,
    );
    final vRow = vSim.rows.single;

    expect(vRow.noticeMissed, isFalse);
    expect(vRow.exitDate, DateTime(2027, 3, 1));
    expect(vRow.noticeLimit, DateTime(2026, 12, 31));
    expect(vSim.lastExit, DateTime(2027, 3, 1));
  });

  test('un préavis dépassé repousse l\'arrêt au renouvellement suivant', () {
    final vSim = simulateCancel(
      [sub('a', period: BillingPeriod.yearly, renewal: DateTime(2027, 1, 10), notice: 60)],
      {'a'},
      vNow,
    );
    final vRow = vSim.rows.single;

    expect(vRow.noticeMissed, isTrue);
    expect(vRow.exitDate, DateTime(2028, 1, 10));
    expect(vRow.noticeLimit, DateTime(2027, 11, 11));
  });

  test('sans date ni préavis, aucune date n\'est inventée', () {
    final vSim = simulateCancel([sub('a')], {'a'}, vNow);

    expect(vSim.rows.single.exitDate, isNull);
    expect(vSim.rows.single.noticeLimit, isNull);
    expect(vSim.lastExit, isNull);
  });

  test('rien de choisi : zéro', () {
    final vSim = simulateCancel([sub('a')], <String>{}, vNow);

    expect(vSim.rows, isEmpty);
    expect(vSim.yearlyCents, 0);
  });
}
