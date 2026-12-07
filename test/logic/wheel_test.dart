import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/agenda.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/wheel.dart';

DueEvent _event(DateTime pDate, {DueFamily pFamily = DueFamily.subscription}) => DueEvent(
  item: JalonItem(id: 'x', family: pFamily, name: 'x'),
  kind: DueKind.renewal,
  date: pDate,
);

void main() {
  final vNow = DateTime(2026, 12, 6, 19, 30);

  test('une échéance dans la fenêtre prend sa place sur l\'anneau', () {
    final vDots = wheelDots([_event(DateTime(2027, 1, 5))], vNow);

    expect(vDots.single.fraction, 0.5);
    expect(vDots.single.layer, 0);
    expect(vDots.single.family, DueFamily.subscription);
  });

  test('les échéances hors de la fenêtre sont laissées de côté', () {
    final vDots = wheelDots([_event(DateTime(2026, 12, 5)), _event(DateTime(2027, 3, 1))], vNow);

    expect(vDots, isEmpty);
  });

  test('deux échéances voisines changent de couche, puis la couche revient à zéro', () {
    final vDots = wheelDots([
      _event(DateTime(2026, 12, 12)),
      _event(DateTime(2026, 12, 14), pFamily: DueFamily.upkeep),
      _event(DateTime(2026, 12, 15), pFamily: DueFamily.warranty),
      _event(DateTime(2026, 12, 16)),
      _event(DateTime(2027, 1, 20)),
    ], vNow);

    expect(vDots.map((pDot) => pDot.layer), [0, 1, 2, 0, 0]);
    expect(vDots[1].family, DueFamily.upkeep);
  });

  test('la fenêtre se règle', () {
    final vDots = wheelDots([_event(DateTime(2027, 1, 6))], vNow, pSpan: 30);

    expect(vDots, isEmpty);
    expect(wheelDots([_event(DateTime(2027, 1, 5))], vNow, pSpan: 30), hasLength(1));
  });

  test('deux points identiques sont égaux, pour que le cadran ne se redessine pas pour rien', () {
    const vA = WheelDot(family: DueFamily.warranty, fraction: 0.5, layer: 1);
    const vB = WheelDot(family: DueFamily.warranty, fraction: 0.5, layer: 1);

    expect(vA, vB);
    expect(vA.hashCode, vB.hashCode);
    expect(vA, isNot(const WheelDot(family: DueFamily.upkeep, fraction: 0.5, layer: 1)));
  });
}
