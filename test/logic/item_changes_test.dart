import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/item_changes.dart';

JalonItem _box({
  String pName = 'Box',
  int? pAmount = 1999,
  BillingPeriod? pPeriod = BillingPeriod.monthly,
  DateTime? pRenewal,
  int? pNotice,
  bool pStopped = false,
  DateTime? pPaused,
  List<PriceChange> pPriceChanges = const [],
  List<ItemChange> pChanges = const [],
}) => JalonItem(
  id: 'a',
  family: DueFamily.subscription,
  name: pName,
  amountCents: pAmount,
  period: pPeriod,
  renewal: pRenewal ?? DateTime(2026, 12, 20),
  noticeDays: pNotice,
  stopped: pStopped,
  pausedUntil: pPaused,
  priceChanges: pPriceChanges,
  changes: pChanges,
);

void main() {
  final vNow = DateTime(2026, 12, 19, 10);

  test('rien ne change : aucune modification', () {
    expect(diffItem(_box(), _box(), vNow), isEmpty);
  });

  test('chaque champ suivi est noté avec l\'ancienne et la nouvelle valeur', () {
    final vOld = _box();
    final vNew = _box(
      pName: 'Box fibre',
      pAmount: 2499,
      pPeriod: BillingPeriod.yearly,
      pRenewal: DateTime(2027, 1, 5),
      pNotice: 30,
      pStopped: true,
      pPaused: DateTime(2027, 2, 1),
    );

    final vDiff = diffItem(vOld, vNew, vNow);
    final vByKind = {for (final vChange in vDiff) vChange.kind: vChange};

    expect(vDiff, hasLength(7));
    expect(vByKind[ItemChangeKind.name]!.from, 'Box');
    expect(vByKind[ItemChangeKind.name]!.to, 'Box fibre');
    expect(vByKind[ItemChangeKind.amount]!.from, '1999');
    expect(vByKind[ItemChangeKind.amount]!.to, '2499');
    expect(vByKind[ItemChangeKind.period]!.to, 'yearly');
    expect(vByKind[ItemChangeKind.renewal]!.from, '2026-12-20');
    expect(vByKind[ItemChangeKind.renewal]!.to, '2027-01-05');
    expect(vByKind[ItemChangeKind.notice]!.from, isNull);
    expect(vByKind[ItemChangeKind.notice]!.to, '30');
    expect(vByKind[ItemChangeKind.stopped]!.from, 'false');
    expect(vByKind[ItemChangeKind.stopped]!.to, 'true');
    expect(vByKind[ItemChangeKind.paused]!.to, '2027-02-01');
    expect(vDiff.every((pChange) => pChange.date == vNow), isTrue);
  });

  test('un rythme d\'entretien est noté, et une valeur retirée devient vide', () {
    final vOld = const JalonItem(
      id: 'u',
      family: DueFamily.upkeep,
      name: 'Vidange',
      everyMonths: 12,
      everyKm: 15000,
    );
    final vNew = const JalonItem(
      id: 'u',
      family: DueFamily.upkeep,
      name: 'Vidange',
      everyMonths: 24,
    );

    final vDiff = diffItem(vOld, vNew, vNow);

    expect(vDiff.map((pChange) => pChange.kind), [
      ItemChangeKind.everyMonths,
      ItemChangeKind.everyKm,
    ]);
    expect(vDiff.last.from, '15000');
    expect(vDiff.last.to, isNull);
  });

  test('un montant déjà noté en changement de prix n\'est pas répété', () {
    final vChange = PriceChange(date: vNow, fromCents: 1999, toCents: 2499);

    final vDiff = diffItem(_box(), _box(pAmount: 2499, pPriceChanges: [vChange]), vNow);

    expect(vDiff, isEmpty);
  });

  test('withChanges prolonge le journal de l\'ancien élément, pas celui du nouveau', () {
    final vBefore = ItemChange(
      date: DateTime(2026, 11, 1),
      kind: ItemChangeKind.notice,
      from: '15',
      to: '30',
    );
    final vOld = _box(pChanges: [vBefore]);
    // Un formulaire reconstruit l'élément sans journal
    final vSaved = withChanges(vOld, _box(pName: 'Box fibre'), vNow);

    expect(vSaved.changes, hasLength(2));
    expect(vSaved.changes.first.kind, ItemChangeKind.notice);
    expect(vSaved.changes.last.kind, ItemChangeKind.name);
  });

  test('withChanges garde le journal tel quel quand rien ne change', () {
    final vBefore = ItemChange(date: DateTime(2026, 11, 1), kind: ItemChangeKind.name, from: 'A');
    final vSaved = withChanges(_box(pChanges: [vBefore]), _box(), vNow);

    expect(vSaved.changes.single.from, 'A');
  });

  test('le journal ne garde que les modifications les plus récentes', () {
    final vFull = [
      for (var vIndex = 0; vIndex < maxItemChanges; vIndex++)
        ItemChange(
          date: DateTime(2026, 1, 1).add(Duration(days: vIndex)),
          kind: ItemChangeKind.notice,
          to: '$vIndex',
        ),
    ];

    final vSaved = withChanges(_box(pChanges: vFull), _box(pName: 'Autre'), vNow);

    expect(vSaved.changes, hasLength(maxItemChanges));
    expect(vSaved.changes.first.to, '1');
    expect(vSaved.changes.last.kind, ItemChangeKind.name);
  });

  test('le journal se range et se relit', () {
    final vItem = _box(
      pChanges: [
        ItemChange(date: DateTime(2026, 12, 1), kind: ItemChangeKind.amount, from: '1', to: '2'),
        ItemChange(date: DateTime(2026, 12, 2), kind: ItemChangeKind.paused),
      ],
    );

    final vBack = JalonItem.fromJson(vItem.toJson())!;

    expect(vBack.changes, hasLength(2));
    expect(vBack.changes.first.from, '1');
    expect(vBack.changes.last.kind, ItemChangeKind.paused);
    expect(vBack.changes.last.from, isNull);
    expect(_box().toJson().containsKey('changes'), isFalse);
  });

  test('une entrée de journal illisible est ignorée', () {
    final vJson = _box().toJson()
      ..['changes'] = <Object?>[
        'texte',
        {'date': '2026-12-01', 'kind': 'inconnu'},
        {'kind': 'name'},
        {'date': '2026-12-01', 'kind': 'name', 'from': 3, 'to': 'B'},
      ];

    final vBack = JalonItem.fromJson(vJson)!;

    expect(vBack.changes, hasLength(1));
    expect(vBack.changes.single.from, isNull);
    expect(vBack.changes.single.to, 'B');
  });

  test('un passage d\'entretien ajouté ou retiré entre au journal', () {
    final vOld = _box();
    final vDone = vOld.copyWith(
      history: [DoneEntry(date: DateTime(2026, 11, 3), costCents: 5000)],
    );
    final vAdded = diffItem(vOld, vDone, DateTime(2026, 12, 19));
    expect(vAdded.single.kind, ItemChangeKind.done);
    expect(vAdded.single.from, isNull);
    expect(vAdded.single.to, '2026-11-03');

    final vRemoved = diffItem(vDone, vOld, DateTime(2026, 12, 19));
    expect(vRemoved.single.from, '2026-11-03');
    expect(vRemoved.single.to, isNull);

    expect(diffItem(vDone, vDone, DateTime(2026, 12, 19)), isEmpty);
  });
}
