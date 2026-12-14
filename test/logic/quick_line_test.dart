import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/item.dart';
import 'package:jalon/logic/quick_line.dart';

void main() {
  final vNow = DateTime(2026, 12, 6, 10);

  test('nom, montant, rythme et jour sont lus dans une ligne', () {
    final vEntry = parseQuickLine('Streaming test 13,99 par mois le 20', vNow);

    expect(vEntry.name, 'Streaming test');
    expect(vEntry.amountCents, 1399);
    expect(vEntry.period, BillingPeriod.monthly);
    expect(vEntry.renewal, DateTime(2026, 12, 20));
  });

  test('un jour passé est reporté au mois suivant', () {
    expect(parseQuickLine('Box 30 € /mois le 3', vNow).renewal, DateTime(2027, 1, 3));
  });

  test('une date complète, avec mois en lettres ou en chiffres, est lue', () {
    expect(
      parseQuickLine('Assurance 240 euros par an le 15 mars 2027', vNow).renewal,
      DateTime(2027, 3, 15),
    );
    expect(parseQuickLine('Assurance 240 par an le 15/03', vNow).renewal, DateTime(2027, 3, 15));
    expect(parseQuickLine('Assurance 240 par an le 15/03/27', vNow).renewal, DateTime(2027, 3, 15));
    expect(parseQuickLine('Assurance annuelle 240', vNow).period, BillingPeriod.yearly);
  });

  test('le rythme trimestriel est reconnu', () {
    final vEntry = parseQuickLine('Eau 45,50 par trimestre', vNow);

    expect(vEntry.period, BillingPeriod.quarterly);
    expect(vEntry.amountCents, 4550);
    expect(vEntry.name, 'Eau');
  });

  test('un 31 en février est ramené au dernier jour du mois', () {
    expect(parseQuickLine('Test le 31/02/2027', vNow).renewal, DateTime(2027, 2, 28));
  });

  test('une ligne sans chiffre ne garde que le nom', () {
    final vEntry = parseQuickLine('  Mutuelle  ', vNow);

    expect(vEntry.name, 'Mutuelle');
    expect(vEntry.amountCents, isNull);
    expect(vEntry.period, isNull);
    expect(vEntry.renewal, isNull);
  });

  test('un jour impossible n\'est pas retenu', () {
    expect(parseQuickLine('Test le 45', vNow).renewal, isNull);
    expect(parseQuickLine('Test le 12/15', vNow).renewal, isNull);
  });
}
