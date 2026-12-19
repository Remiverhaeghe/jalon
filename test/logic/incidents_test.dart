import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/incidents.dart';

void main() {
  Incident incident(
    String pId,
    IncidentKind pKind,
    DateTime pDiscovered, {
    DateTime? pDeclared,
    DateTime? pClosed,
  }) => Incident(
    id: pId,
    title: 'Sinistre $pId',
    kind: pKind,
    discoveredOn: pDiscovered,
    declaredOn: pDeclared,
    closedOn: pClosed,
  );

  test('délais minimaux : 5 jours ouvrés, 2 pour un vol, 30 jours pour une catastrophe', () {
    final vDay = DateTime(2026, 12, 18);

    expect(incident('a', IncidentKind.general, vDay).deadline, DateTime(2026, 12, 28));
    expect(incident('b', IncidentKind.theft, vDay).deadline, DateTime(2026, 12, 22));
    expect(incident('c', IncidentKind.naturalDisaster, vDay).deadline, DateTime(2027, 1, 17));
  });

  test('jours restants : null une fois déclaré, négatif quand le délai est passé', () {
    final vOpen = incident('a', IncidentKind.theft, DateTime(2026, 12, 18));

    expect(vOpen.daysLeft(DateTime(2026, 12, 18, 9)), 4);
    expect(vOpen.daysLeft(DateTime(2026, 12, 22)), 0);
    expect(vOpen.daysLeft(DateTime(2026, 12, 24)), -2);
    expect(
      vOpen.copyWith(declaredOn: DateTime(2026, 12, 19)).daysLeft(DateTime(2026, 12, 24)),
      isNull,
    );
    expect(vOpen.copyWith(declaredOn: DateTime(2026, 12, 19)).isDeclared, isTrue);
  });

  test('à déclarer : ouverts non déclarés, délai le plus court d\'abord', () {
    final vList = toDeclare([
      incident('long', IncidentKind.naturalDisaster, DateTime(2026, 12, 1)),
      incident('court', IncidentKind.theft, DateTime(2026, 12, 18)),
      incident(
        'declare',
        IncidentKind.general,
        DateTime(2026, 12, 1),
        pDeclared: DateTime(2026, 12, 2),
      ),
      incident('clos', IncidentKind.general, DateTime(2026, 11, 1), pClosed: DateTime(2026, 12, 2)),
    ]);

    expect(vList.map((v) => v.id), ['court', 'long']);
  });

  test('JSON : aller-retour, entrées abîmées ignorées', () {
    final vIncident = Incident(
      id: 'a',
      title: 'Dégât des eaux',
      kind: IncidentKind.general,
      discoveredOn: DateTime(2026, 12, 18),
      insurer: 'Assureur fictif',
      declaredOn: DateTime(2026, 12, 19),
      closedOn: DateTime(2027, 2, 1),
      receivedCents: 45000,
    );
    final vBack = incidentsFromJson(incidentsToJson([vIncident])).single;

    expect(vBack.insurer, 'Assureur fictif');
    expect(vBack.declaredOn, DateTime(2026, 12, 19));
    expect(vBack.closedOn, DateTime(2027, 2, 1));
    expect(vBack.receivedCents, 45000);
    expect(
      incidentsFromJson([
        'x',
        {'id': 'a', 'title': 'x', 'kind': 'inconnu', 'discovered': '2026-01-01'},
        {'id': 'b', 'title': 'x', 'kind': 'theft', 'discovered': 'pas une date'},
        {'id': 'c', 'title': 'x', 'kind': 'theft', 'discovered': '2026-01-01', 'received': -1},
      ]).single.receivedCents,
      isNull,
    );
    expect(incidentsFromJson(3), isEmpty);
  });

  test('les photos d\'un sinistre se relisent et se joignent', () {
    final vIncident = Incident(
      id: 'i',
      title: 'Test',
      kind: IncidentKind.theft,
      discoveredOn: DateTime(2026, 12, 1),
      photos: const ['a.jpg', 'b.pdf'],
    );

    expect(Incident.fromJson(vIncident.toJson())!.photos, ['a.jpg', 'b.pdf']);
    expect(vIncident.copyWith(photos: ['c.jpg']).photos, ['c.jpg']);
    expect(vIncident.copyWith(receivedCents: 100).photos, ['a.jpg', 'b.pdf']);
    expect(
      Incident.fromJson({
        'id': 'i',
        'title': 'T',
        'kind': 'theft',
        'discovered': '2026-12-01',
        'photos': ['x.jpg', 3],
      })!.photos,
      ['x.jpg'],
    );
  });
}
