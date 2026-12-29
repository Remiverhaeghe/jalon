import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/car.dart';
import 'package:jalon/logic/car_value.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/item.dart';

JalonItem _insurance(int pYearlyCents) => JalonItem(
  id: 'a',
  family: DueFamily.subscription,
  name: 'Assurance fictive',
  group: 'Ma voiture',
  amountCents: pYearlyCents,
  period: BillingPeriod.yearly,
);

Car _car(int? pValue) => Car(
  id: 'c',
  name: 'Ma voiture',
  fuel: CarFuel.petrol,
  firstRegistration: DateTime(2012),
  valueCents: pValue,
);

void main() {
  valueDateTests();
  final vNow = DateTime(2026, 12, 6);

  test('sans valeur ou sans coût, rien à dire', () {
    expect(carWorth(_car(null), [_insurance(50000)], vNow), isNull);
    expect(carWorth(_car(300000), const [], vNow), isNull);
  });

  test('le niveau suit le coût de l\'année comparé à la valeur', () {
    expect(carWorth(_car(1000000), [_insurance(50000)], vNow)!.level, CarWorth.fine);
    expect(carWorth(_car(80000), [_insurance(50000)], vNow)!.level, CarWorth.watch);
    final vOver = carWorth(_car(40000), [_insurance(50000)], vNow)!;
    expect(vOver.level, CarWorth.over);
    expect(vOver.yearlyCents, 50000);
  });

  test('la valeur survit à l\'enregistrement', () {
    expect(Car.fromJson(_car(123400).toJson())!.valueCents, 123400);
    expect(Car.fromJson(_car(null).toJson())!.valueCents, isNull);
  });
}

void valueDateTests() {
  final vNow = DateTime(2026, 12, 6);
  Car car(int? pValue, DateTime? pOn) => Car(
    id: 'c',
    name: 'Ma voiture',
    fuel: CarFuel.petrol,
    firstRegistration: DateTime(2012),
    valueCents: pValue,
    valueOn: pOn,
  );

  test('la valeur se périme après un an, ou sans date', () {
    expect(carValueStale(car(null, null), vNow), isFalse);
    expect(carValueStale(car(100000, null), vNow), isTrue);
    expect(carValueStale(car(100000, DateTime(2026, 6)), vNow), isFalse);
    expect(carValueStale(car(100000, DateTime(2025, 11)), vNow), isTrue);
    expect(Car.fromJson(car(100000, DateTime(2026, 6, 1)).toJson())!.valueOn, DateTime(2026, 6));
  });
}
