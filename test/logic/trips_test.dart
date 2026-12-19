import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/identity_documents.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/trips.dart';

import '../support/fakes.dart';

void main() {
  final vTrip = Trip(
    id: 't1',
    destination: 'Lisbonne',
    start: DateTime(2027, 3, 10),
    end: DateTime(2027, 3, 17),
    travellers: const ['', 'lea'],
  );
  const vFolders = [
    PaperFolder(id: 'f1', name: 'Moi'),
    PaperFolder(id: 'f2', name: 'Léa', ownerId: 'lea'),
  ];

  test('compte à rebours et fin du voyage', () {
    expect(vTrip.daysToGo(DateTime(2027, 3, 1)), 9);
    expect(vTrip.daysToGo(DateTime(2027, 3, 12)), -2);
    expect(vTrip.isOver(DateTime(2027, 3, 17)), isFalse);
    expect(vTrip.isOver(DateTime(2027, 3, 18)), isTrue);
  });

  test('JSON aller-retour, entrées invalides ignorées', () {
    final vBack = tripsFromJson(tripsToJson([vTrip, vTrip.copyWith(destination: 'Rome')]));
    expect(vBack.map((v) => v.destination), ['Lisbonne', 'Rome']);
    expect(vBack.first.travellers, ['', 'lea']);
    expect(
      tripsFromJson([
        'x',
        {'id': 'a', 'destination': ' ', 'start': '2027-01-01', 'end': '2027-01-02'},
        {'id': 'b', 'destination': 'Ici', 'start': '2027-01-05', 'end': '2027-01-02'},
        {'id': 'c', 'destination': 'Là', 'start': '2027-01-01', 'end': '2027-01-02'},
      ]).map((v) => v.id),
      ['c'],
    );
    expect(tripsFromJson('rien'), isEmpty);
    expect(tripsFromJson(tripsToJson([vTrip.copyWith(travellers: const [])])).single.travellers, [
      '',
    ]);
  });

  test('à venir d\'abord, puis les finis du plus récent au plus ancien', () {
    final vNow = DateTime(2027, 3, 1);
    final vOld = vTrip.copyWith(start: DateTime(2026, 7, 1), end: DateTime(2026, 7, 8));
    final vOlder = Trip(
      id: 'o',
      destination: 'Vieux',
      start: DateTime(2025, 7, 1),
      end: DateTime(2025, 7, 8),
    );
    final vLater = Trip(
      id: 'l',
      destination: 'Plus tard',
      start: DateTime(2027, 8, 1),
      end: DateTime(2027, 8, 8),
    );

    expect(sortedTrips([vOlder, vLater, vOld, vTrip], vNow).map((v) => v.id), [
      vTrip.id,
      'l',
      vOld.id,
      'o',
    ]);
  });

  test('alertes : pièce absente, expirée avant le retour, expirant peu après, valable', () {
    final vDocs = [
      IdentityDocument(
        id: 'd1',
        folderId: 'f1',
        kind: IdentityKind.passport,
        expires: DateTime(2027, 3, 1),
      ),
    ];
    var vAlerts = tripAlerts(vTrip, vFolders, vDocs);
    expect(vAlerts.map((v) => (v.travellerId, v.problem)), [
      ('', TripProblem.expiresBeforeReturn),
      ('lea', TripProblem.noDocument),
    ]);

    vAlerts = tripAlerts(vTrip, vFolders, [
      IdentityDocument(
        id: 'd1',
        folderId: 'f1',
        kind: IdentityKind.idCard,
        expires: DateTime(2027, 5, 1),
      ),
      IdentityDocument(
        id: 'd2',
        folderId: 'f2',
        kind: IdentityKind.idCard,
        expires: DateTime(2030, 1, 1),
      ),
      const IdentityDocument(id: 'd3', folderId: 'f2', kind: IdentityKind.drivingLicence),
    ]);
    expect(vAlerts.single.problem, TripProblem.expiresSoonAfterReturn);
    expect(vAlerts.single.document?.id, 'd1');

    expect(
      tripAlerts(vTrip, vFolders, [
        const IdentityDocument(id: 'd1', folderId: 'f1', kind: IdentityKind.passport),
        IdentityDocument(
          id: 'd2',
          folderId: 'f2',
          kind: IdentityKind.passport,
          expires: DateTime(2030, 1, 1),
        ),
      ]),
      isEmpty,
    );
  });

  test('la liste avant de partir se range en JSON et ignore les points inconnus', () {
    final vDone = vTrip.copyWith(done: ['insurance', 'visa']);
    expect(vDone.doneCount, 2);
    expect(vDone.isDone(TripCheck.visa), isTrue);
    expect(vDone.isDone(TripCheck.mailProxy), isFalse);

    final vBack = tripsFromJson(tripsToJson([vDone])).single;
    expect(vBack.done, ['insurance', 'visa']);
    expect(tripsToJson([vTrip]).single, isNot(contains('done')));

    final vJson = vDone.toJson()..['done'] = ['insurance', 'inconnu', 3];
    expect(Trip.fromJson(vJson)!.done, ['insurance']);
  });

  test('les abonnements à mettre en pause : ceux des voyageurs, en cours, pas déjà en pause', () {
    final vNow = DateTime(2027, 3, 1);
    JalonItem sub(String pId, String pName, {String pOwner = '', bool pStopped = false}) =>
        sampleSubscription(pId: pId, pName: pName, pStopped: pStopped).copyWith(ownerId: pOwner);
    final vItems = [
      sub('b', 'Zèbre'),
      sub('a', 'abonnement léa', pOwner: 'lea'),
      sub('c', 'Arrêté', pStopped: true),
      sub('d', 'De Paul', pOwner: 'paul'),
      sub('e', 'Déjà en pause').copyWith(pausedUntil: DateTime(2027, 4)),
      sub('f', 'Pause trop courte').copyWith(pausedUntil: DateTime(2027, 3, 5)),
      const JalonItem(id: 'g', family: DueFamily.upkeep, name: 'Entretien'),
    ];

    expect(pausableForTrip(vItems, vTrip, vNow).map((v) => v.id), ['a', 'f', 'b']);
  });
}
