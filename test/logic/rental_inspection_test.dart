import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_inspection.dart';

RentalInspection inspection(
  String pId,
  InspectionKind pKind,
  DateTime pDate,
  List<RoomCheck> pRooms, {
  String pUnit = 'v',
}) => RentalInspection(id: pId, unitId: pUnit, kind: pKind, date: pDate, rooms: pRooms);

void main() {
  final vEntry = inspection('e', InspectionKind.entry, DateTime(2024, 9, 1), const [
    RoomCheck(name: 'Salon'),
    RoomCheck(name: 'Cuisine', state: RoomState.worn),
    RoomCheck(name: 'Chambre'),
  ]);

  test('les pièces plus abîmées qu\'à l\'entrée sont repérées sans tenir compte de la casse', () {
    final vExit = inspection('s', InspectionKind.exit, DateTime(2026, 8, 31), const [
      RoomCheck(name: ' salon ', state: RoomState.damaged, note: 'Trou au mur'),
      RoomCheck(name: 'Cuisine', state: RoomState.worn),
      RoomCheck(name: 'Chambre', state: RoomState.worn),
      RoomCheck(name: 'Balcon', state: RoomState.damaged),
    ]);

    final vWorse = worsenedRooms(vEntry, vExit);

    expect(vWorse.map((pRoom) => pRoom.name.trim()), ['salon', 'Chambre']);
  });

  test(
    'l\'entrée retenue est la plus récente du même logement, au plus tard le jour de la sortie',
    () {
      final vLater = inspection('e2', InspectionKind.entry, DateTime(2025, 9, 1), const []);
      final vFuture = inspection('e3', InspectionKind.entry, DateTime(2027, 1, 1), const []);
      final vOther = inspection(
        'e4',
        InspectionKind.entry,
        DateTime(2026, 1, 1),
        const [],
        pUnit: 'x',
      );
      final vExit = inspection('s', InspectionKind.exit, DateTime(2026, 8, 31), const []);

      expect(entryFor([vEntry, vLater, vFuture, vOther, vExit], vExit)?.id, 'e2');
      expect(entryFor([vFuture, vOther], vExit), isNull);
    },
  );

  test('un état des lieux passe par le JSON, et les lignes illisibles sont écartées', () {
    final vOne = RentalInspection(
      id: 'a',
      unitId: 'v',
      kind: InspectionKind.exit,
      date: DateTime(2026, 8, 31),
      tenant: 'Locataire fictif',
      notes: 'Clés rendues',
      photos: const ['a.jpg'],
      rooms: const [RoomCheck(name: 'Salon', state: RoomState.worn, note: 'Rayures')],
    );

    final vBack = RentalData.fromJson(
      const RentalData().withInspection(vOne).toJson(),
    ).inspections.single;

    expect(vBack.kind, InspectionKind.exit);
    expect(vBack.tenant, 'Locataire fictif');
    expect(vBack.notes, 'Clés rendues');
    expect(vBack.photos, ['a.jpg']);
    expect(vBack.rooms.single.state, RoomState.worn);
    expect(vBack.rooms.single.note, 'Rayures');
    expect(RentalInspection.fromJson('x'), isNull);
    expect(RentalInspection.fromJson(const {'id': 'a', 'unit': 'v', 'kind': 'zzz'}), isNull);
    expect(RoomCheck.fromJson(const {'name': ' '}), isNull);
    expect(RoomCheck.fromJson(3), isNull);
    expect(RoomCheck.fromJson(const {'name': 'Salon', 'state': '?'})?.state, RoomState.good);
  });

  test('les états des lieux se retrouvent par logement, du plus récent au plus ancien', () {
    final vNew = inspection('n', InspectionKind.exit, DateTime(2026, 8, 31), const []);
    final vData =
        const RentalData(
              units: [RentalUnit(id: 'v', name: 'Studio fictif')],
            )
            .withInspection(vEntry)
            .withInspection(vNew)
            .withInspection(
              inspection('o', InspectionKind.entry, DateTime(2020, 1, 1), const [], pUnit: 'x'),
            );

    expect(vData.inspectionsOf('v').map((pOne) => pOne.id), ['n', 'e']);
    expect(vData.withoutInspection('n').inspectionsOf('v').map((pOne) => pOne.id), ['e']);
    expect(vData.withoutUnit('v').inspections.map((pOne) => pOne.id), ['o']);
  });
}
