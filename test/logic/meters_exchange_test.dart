import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/meters.dart';
import 'package:jalon/logic/meters_exchange.dart';

void main() {
  test('le fichier des compteurs porte le format, la date et les relevés de chaque compteur', () {
    final vJson =
        jsonDecode(
              exportMetersExchange([
                Meter(
                  id: 'e',
                  kind: MeterKind.electricity,
                  label: 'maison',
                  readings: [
                    MeterReading(date: DateTime(2026, 10, 28), value: 1000),
                    MeterReading(date: DateTime(2026, 12, 2), value: 1350.5),
                  ],
                ),
                const Meter(id: 'w', kind: MeterKind.water),
              ], DateTime(2026, 12, 18)),
            )
            as Map<String, Object?>;

    expect(vJson['format'], metersExchangeFormat);
    expect(vJson['source'], 'jalon');
    final vMeters = vJson['meters']! as List<Object?>;
    expect(vMeters, hasLength(2));
    final vElectricity = vMeters.first! as Map<String, Object?>;
    expect(vElectricity['kind'], 'electricity');
    expect((vElectricity['readings']! as List<Object?>).last, {
      'date': '2026-12-02',
      'value': 1350.5,
    });
  });
}
