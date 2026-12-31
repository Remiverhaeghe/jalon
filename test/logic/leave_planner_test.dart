import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/leave_planner.dart';

void main() {
  test('Pâques et les onze jours fériés', () {
    expect(easterSunday(2026), DateTime(2026, 4, 5));
    expect(easterSunday(2027), DateTime(2027, 3, 28));
    expect(easterSunday(2025), DateTime(2025, 4, 20));
    final vHolidays = frenchHolidays(2026);
    expect(vHolidays.length, 11);
    expect(vHolidays, containsAll([DateTime(2026, 4, 6), DateTime(2026, 5, 14)]));
    expect(vHolidays, contains(DateTime(2026, 5, 25)));
  });

  test('la période de congés finit le 31 mai', () {
    expect(leavePeriodEnd(DateTime(2026, 12, 30)), DateTime(2027, 5, 31));
    expect(leavePeriodEnd(DateTime(2026, 5, 31)), DateTime(2026, 5, 31));
    expect(leavePeriodEnd(DateTime(2026, 6, 1)), DateTime(2027, 5, 31));
  });

  test('le fractionnement : 1 jour de 3 à 5, 2 jours à partir de 6', () {
    expect(
      [
        for (final vN in [0, 2, 3, 5, 6, 12]) fractionBonus(vN),
      ],
      [0, 0, 1, 1, 2, 2],
    );
    expect(outsideMainLeavePeriod(DateTime(2026, 11)), isTrue);
    expect(outsideMainLeavePeriod(DateTime(2026, 4, 30)), isTrue);
    expect(outsideMainLeavePeriod(DateTime(2026, 5)), isFalse);
    expect(outsideMainLeavePeriod(DateTime(2026, 10, 31)), isFalse);
  });

  test('un seul jour posé : le pont de l\'Ascension rend quatre jours de repos', () {
    final vWindows = bestLeaveWindows(
      pFrom: DateTime(2026, 5),
      pTo: DateTime(2026, 5, 31),
      pMaxLeaveDays: 1,
    );

    expect(vWindows.single.start, DateTime(2026, 5, 15));
    expect(vWindows.single.leaveDays, 1);
    expect(vWindows.single.restStart, DateTime(2026, 5, 14));
    expect(vWindows.single.restEnd, DateTime(2026, 5, 17));
    expect(vWindows.single.restDays, 4);
    expect(vWindows.single.ratio, 4);
  });

  test('le jour non travaillé pris dans le repos est décompté avec les jours posés', () {
    final vWindows = bestLeaveWindows(
      pFrom: DateTime(2026, 5, 11),
      pTo: DateTime(2026, 5, 24),
      pMaxLeaveDays: 2,
      pOffWeekdays: {DateTime.monday},
    );
    final vBridge = vWindows.singleWhere((pOne) => pOne.start == DateTime(2026, 5, 15));

    expect(vBridge.leaveDays, 1);
    expect(vBridge.chargedDays, 2);
    expect(vBridge.restStart, DateTime(2026, 5, 14));
    expect(vBridge.restEnd, DateTime(2026, 5, 18));
    expect(vBridge.restDays, 5);
    expect(vBridge.ratio, 2.5);
  });

  test('sans jour non travaillé, rien de plus n\'est décompté', () {
    final vWindows = bestLeaveWindows(
      pFrom: DateTime(2026, 5, 11),
      pTo: DateTime(2026, 5, 24),
      pMaxLeaveDays: 2,
    );

    expect(vWindows.single.leaveDays, vWindows.single.chargedDays);
  });

  test('un jour non travaillé en milieu de semaine rend la période trop chère', () {
    expect(
      bestLeaveWindows(
        pFrom: DateTime(2026, 6, 8),
        pTo: DateTime(2026, 6, 12),
        pMaxLeaveDays: 4,
        pOffWeekdays: {DateTime.wednesday},
      ),
      isEmpty,
    );
  });

  test('les jours posés en hiver comptent pour le fractionnement', () {
    final vWindows = bestLeaveWindows(
      pFrom: DateTime(2026, 12, 21),
      pTo: DateTime(2027, 1, 3),
      pMaxLeaveDays: 4,
      pCount: 1,
    );

    expect(vWindows, isNotEmpty);
    expect(vWindows.first.outsideDays, vWindows.first.leaveDays);
  });
}
