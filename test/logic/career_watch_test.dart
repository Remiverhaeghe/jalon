import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/career_watch.dart';
import 'package:jalon/logic/payslips.dart';

PayslipFacts _slip(int pYear, int pMonth, {int base = 200000}) =>
    PayslipFacts(period: DateTime(pYear, pMonth), baseCents: base, grossCents: base + 100000);

void main() {
  List<PayslipFacts> flat() => [
    for (var vIndex = 0; vIndex < 31; vIndex++)
      _slip(2024 + (5 + vIndex) ~/ 12, (5 + vIndex) % 12 + 1),
  ];

  test('deux signaux allumés depuis sept mois', () {
    final vStreak = searchStreakMonths(
      pJob: null,
      pSlips: flat(),
      pActivityPercent: 100,
      pNow: DateTime(2026, 12),
    );

    expect(vStreak, 7);
  });

  test('le plafond de mois borne le compte', () {
    final vStreak = searchStreakMonths(
      pJob: null,
      pSlips: flat(),
      pActivityPercent: 100,
      pNow: DateTime(2026, 12),
      pMaxMonths: 3,
    );

    expect(vStreak, 3);
  });

  test('une hausse récente éteint les signaux', () {
    final vSlips = [...flat().sublist(0, 30), _slip(2026, 12, base: 220000)];
    final vStreak = searchStreakMonths(
      pJob: null,
      pSlips: vSlips,
      pActivityPercent: 100,
      pNow: DateTime(2026, 12),
    );

    expect(vStreak, 0);
  });

  test('sans bulletin, rien', () {
    expect(
      searchStreakMonths(
        pJob: null,
        pSlips: const [],
        pActivityPercent: 100,
        pNow: DateTime(2026, 12),
      ),
      0,
    );
  });
}
