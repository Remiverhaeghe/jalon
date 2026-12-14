import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/exchange.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';

String _file(List<Map<String, Object?>> pItems, {String pSource = 'home', int pVersion = 1}) =>
    jsonEncode({'format': exchangeFormat, 'version': pVersion, 'source': pSource, 'items': pItems});

void main() {
  final vItems = [
    JalonItem(
      id: '1',
      family: DueFamily.upkeep,
      name: 'Chaudière',
      group: 'Maison',
      everyMonths: 12,
      history: [DoneEntry(date: DateTime(2026, 5, 10))],
    ),
    JalonItem(
      id: '2',
      family: DueFamily.warranty,
      name: 'Lave-linge',
      purchased: DateTime(2025, 2, 3),
      warrantyMonths: 24,
    ),
    const JalonItem(id: '3', family: DueFamily.subscription, name: 'Fibre'),
    const JalonItem(
      id: '4',
      family: DueFamily.upkeep,
      name: 'Arrêté',
      everyMonths: 6,
      stopped: true,
    ),
  ];

  test("l'export garde l'entretien et les garanties actifs, avec un identifiant préfixé", () {
    final vJson = jsonDecode(exportExchange(vItems, DateTime(2026, 12, 1))) as Map<String, Object?>;
    final vOut = (vJson['items']! as List).cast<Map<String, Object?>>();

    expect(vJson['format'], exchangeFormat);
    expect(vJson['source'], 'jalon');
    expect(vOut.map((pItem) => pItem['id']), ['jalon:1', 'jalon:2']);
    expect(vOut[0]['last'], '2026-05-10');
    expect(vOut[0]['group'], 'Maison');
    expect(vOut[1]['purchased'], '2025-02-03');
  });

  test('un fichier de Jalon lui-même est refusé à la lecture', () {
    expect(importExchange(exportExchange(vItems, DateTime(2026, 12, 1))), isNull);
  });

  test("lit l'entretien et les garanties d'une autre appli", () {
    final vRead = importExchange(
      _file([
        {
          'id': 'home:clim-salon',
          'family': 'upkeep',
          'name': 'Clim salon',
          'everyMonths': 12,
          'last': '2026-04-02',
        },
        {
          'id': 'atelier:poele',
          'family': 'warranty',
          'name': 'Poêle',
          'purchased': '2026-01-15',
          'warrantyMonths': 60,
        },
      ]),
    )!;

    expect(vRead, hasLength(2));
    expect(vRead[0].id, 'home:clim-salon');
    expect(vRead[0].everyMonths, 12);
    expect(vRead[0].lastDone, DateTime(2026, 4, 2));
    expect(vRead[1].warrantyMonths, 60);
    expect(vRead[1].remindDays, JalonItem.warrantyRemindDays);
  });

  test('une ligne inutilisable est laissée de côté, le reste est gardé', () {
    final vRead = importExchange(
      _file([
        {'id': '', 'family': 'upkeep', 'name': 'Sans id', 'everyMonths': 12},
        {'id': 'a', 'family': 'upkeep', 'name': 'Rythme nul', 'everyMonths': 0},
        {'id': 'b', 'family': 'warranty', 'name': 'Sans achat', 'warrantyMonths': 12},
        {'id': 'c', 'family': 'subscription', 'name': 'Abonnement'},
        {'id': 'd', 'family': 'upkeep', 'name': '  ', 'everyMonths': 3},
        {'id': 'e', 'family': 'upkeep', 'name': 'Bon', 'everyMonths': 3},
      ]),
    )!;

    expect(vRead.map((pItem) => pItem.id), ['e']);
  });

  test('un texte qui n\'est pas au bon format donne null', () {
    expect(importExchange('pas du json'), isNull);
    expect(importExchange('[]'), isNull);
    expect(importExchange(_file([], pVersion: 2)), isNull);
    expect(importExchange(jsonEncode({'format': 'autre', 'version': 1, 'items': []})), isNull);
    expect(
      importExchange(jsonEncode({'format': exchangeFormat, 'version': 1, 'source': 'home'})),
      isNull,
    );
  });

  test("un second envoi ne double rien et laisse l'existant intact", () {
    final vRead = importExchange(
      _file([
        {'id': 'home:clim', 'family': 'upkeep', 'name': 'Clim', 'everyMonths': 12},
        {'id': 'home:vmc', 'family': 'upkeep', 'name': 'VMC', 'everyMonths': 6},
      ]),
    )!;
    final vExisting = [vRead.first.copyWith(note: 'ma note')];

    final vNew = newFromExchange(vExisting, vRead);

    expect(vNew.map((pItem) => pItem.id), ['home:vmc']);
    expect(newFromExchange([...vExisting, ...vNew], vRead), isEmpty);
  });
}
