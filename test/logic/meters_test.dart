import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/meters.dart';

Meter water(List<(DateTime, double)> pReadings) => Meter(
  id: 'm',
  kind: MeterKind.water,
  readings: [for (final (vDate, vValue) in pReadings) MeterReading(date: vDate, value: vValue)],
);

void main() {
  final vNow = DateTime(2026, 12, 18);

  test('un relevé se range à sa place et remplace celui du même jour', () {
    final vMeter = water([(DateTime(2026, 1, 1), 10)])
        .withReading(MeterReading(date: DateTime(2026, 3, 1), value: 30))
        .withReading(MeterReading(date: DateTime(2026, 2, 1), value: 20))
        .withReading(MeterReading(date: DateTime(2026, 2, 1, 18), value: 21));

    expect(vMeter.readings.map((pItem) => pItem.value), [10, 21, 30]);
    expect(vMeter.withoutReading(DateTime(2026, 2, 1)).readings, hasLength(2));
    expect(vMeter.last!.value, 30);
  });

  test('le compteur s\'écrit et se relit ; un relevé abîmé est écarté', () {
    final vMeter = Meter(
      id: 'e',
      kind: MeterKind.electricity,
      label: 'garage',
      readings: [MeterReading(date: DateTime(2026, 5, 2), value: 1234.5)],
    );
    final vBack = metersFromJson(metersToJson([vMeter])).single;
    expect(vBack.kind, MeterKind.electricity);
    expect(vBack.label, 'garage');
    expect(vBack.readings.single.value, 1234.5);
    expect(
      metersFromJson([
        {
          'id': 'x',
          'kind': 'gas',
          'readings': [
            'abîmé',
            {'date': '2026-01-01', 'value': 'x'},
          ],
        },
        {'id': 'y', 'kind': 'inconnu'},
        'rien',
      ]).single.readings,
      isEmpty,
    );
    expect(metersFromJson('rien'), isEmpty);
    expect(MeterKind.gas.unit, 'm³');
  });

  test('la consommation par jour et par mois suit les relevés', () {
    final vMeter = water([
      (DateTime(2026, 1, 1), 100),
      (DateTime(2026, 2, 1), 131),
      (DateTime(2026, 3, 1), 159),
    ]);

    expect(usePerDay(vMeter, DateTime(2026, 3, 10)), 1);
    // Plus de relevé récent : la dernière période sert
    expect(usePerDay(vMeter, vNow), 1);
    final vMonths = monthlyUse(vMeter, 2026);
    expect(vMonths[0], closeTo(31, 1e-9));
    expect(vMonths[1], closeTo(28, 1e-9));
    expect(vMonths[2], isNull);
    expect(usePerDay(water([(DateTime(2026, 1, 1), 1)]), vNow), isNull);
  });

  test('une période à cheval sur deux mois est répartie au prorata', () {
    final vMonths = monthlyUse(
      water([(DateTime(2026, 1, 20), 0), (DateTime(2026, 2, 10), 42)]),
      2026,
    );
    expect(vMonths[0], closeTo(24, 1e-9));
    expect(vMonths[1], closeTo(18, 1e-9));
  });

  test('une consommation qui s\'emballe est signalée, une petite hausse non', () {
    final vBase = [
      (DateTime(2026, 9, 1), 100.0),
      (DateTime(2026, 9, 11), 101.0),
      (DateTime(2026, 9, 21), 102.0),
      (DateTime(2026, 10, 1), 103.0),
    ];
    final vLeak = meterAlert(
      water([...vBase, (DateTime(2026, 10, 11), 106.0)]),
      DateTime(2026, 10, 12),
    )!;
    expect(vLeak.kind, MeterAlertKind.surge);
    expect(vLeak.perDay, closeTo(0.3, 1e-9));
    expect(vLeak.usual, closeTo(0.1, 1e-9));

    expect(
      meterAlert(water([...vBase, (DateTime(2026, 10, 11), 104.4)]), DateTime(2026, 10, 12)),
      isNull,
    );
  });

  test('un index qui baisse ou un relevé trop ancien sont signalés', () {
    expect(
      meterAlert(water([(DateTime(2026, 9, 1), 100), (DateTime(2026, 9, 11), 90)]), vNow)!.kind,
      MeterAlertKind.backwards,
    );
    final vStale = meterAlert(water([(DateTime(2026, 11, 1), 100)]), vNow)!;
    expect(vStale.kind, MeterAlertKind.stale);
    expect(vStale.days, 47);
    expect(meterAlert(water([(DateTime(2026, 12, 1), 100)]), vNow), isNull);
    expect(meterAlert(water(const []), vNow), isNull);
  });

  test('la médiane d\'un nombre pair de périodes compte', () {
    final vAlert = meterAlert(
      water([
        (DateTime(2026, 9, 1), 0),
        (DateTime(2026, 9, 11), 1),
        (DateTime(2026, 9, 21), 2),
        (DateTime(2026, 10, 1), 3),
        (DateTime(2026, 10, 11), 5),
        (DateTime(2026, 10, 21), 10),
      ]),
      DateTime(2026, 10, 22),
    )!;
    expect(vAlert.usual, closeTo(0.1, 1e-9));
  });

  test('l\'index se lit sur le texte d\'une photo de compteur', () {
    expect(meterIndexFromText('Compteur 0 1 2 3 4,56 m3'), 1234.56);
    expect(meterIndexFromText('N° 12\n04567\nkWh'), 4567);
    // Le numéro de série est plus long, mais l'index suit le dernier relevé
    expect(meterIndexFromText('Série 98765432\n04567', pLast: 4500), 4567);
    expect(meterIndexFromText('12 kWh'), isNull);
    expect(meterIndexFromText('aucun chiffre'), isNull);
    expect(meterIndexFromText('123.4 et 55555', pLast: 999999), 55555);
  });
}
