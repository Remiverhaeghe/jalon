import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/french_days.dart';

void main() {
  test('Pâques : dates connues', () {
    expect(easterSunday(2024), DateTime(2024, 3, 31));
    expect(easterSunday(2025), DateTime(2025, 4, 20));
    expect(easterSunday(2026), DateTime(2026, 4, 5));
    expect(easterSunday(2027), DateTime(2027, 3, 28));
  });

  test('jours fériés 2026, dont les mobiles', () {
    final vHolidays = frenchHolidays(2026);

    expect(vHolidays, hasLength(11));
    expect(vHolidays, contains(DateTime(2026, 4, 6)));
    expect(vHolidays, contains(DateTime(2026, 5, 14)));
    expect(vHolidays, contains(DateTime(2026, 5, 25)));
    expect(vHolidays, contains(DateTime(2026, 12, 25)));
  });

  test('jour ouvré : ni week-end ni férié', () {
    expect(isBusinessDay(DateTime(2026, 12, 18)), isTrue);
    expect(isBusinessDay(DateTime(2026, 12, 19)), isFalse);
    expect(isBusinessDay(DateTime(2026, 12, 20)), isFalse);
    expect(isBusinessDay(DateTime(2026, 12, 25)), isFalse);
    expect(isBusinessDay(DateTime(2026, 5, 14, 10)), isFalse);
  });

  test('ajouter des jours ouvrés saute week-ends et fériés', () {
    // Vendredi 18 décembre 2026 + 5 : lundi 21, mardi 22, mercredi 23, jeudi 24, samedi/dimanche
    // sautés, vendredi 25 férié, lundi 28
    expect(addBusinessDays(DateTime(2026, 12, 18), 5), DateTime(2026, 12, 28));
    expect(addBusinessDays(DateTime(2026, 12, 18), 2), DateTime(2026, 12, 22));
    expect(addBusinessDays(DateTime(2026, 12, 19, 15), 1), DateTime(2026, 12, 21));
    expect(addBusinessDays(DateTime(2026, 12, 18), 0), DateTime(2026, 12, 18));
    // Passage d'année : jeudi 31 décembre + 1 = lundi 4 janvier (1er janvier férié, week-end)
    expect(addBusinessDays(DateTime(2026, 12, 31), 1), DateTime(2027, 1, 4));
  });
}
