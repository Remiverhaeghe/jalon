import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/tax_history.dart';

void main() {
  const vA = TaxNotice(year: 2024, incomeCents: 3000000, taxCents: 200000);
  const vB = TaxNotice(year: 2025, incomeCents: 3200000, taxCents: 230000);

  test('chaque avis a son écart avec l\'année d\'avant, du plus récent au plus ancien', () {
    final vChanges = taxChanges([vA, vB]);

    expect(vChanges.first.notice.year, 2025);
    expect(vChanges.first.incomeDeltaCents, 200000);
    expect(vChanges.first.taxDeltaCents, 30000);
    expect(vChanges.last.incomeDeltaCents, isNull);
  });

  test('un trou entre deux années ne donne pas d\'écart', () {
    final vChanges = taxChanges([vA, const TaxNotice(year: 2026, incomeCents: 1, taxCents: 1)]);

    expect(vChanges.first.taxDeltaCents, isNull);
  });

  test('un avis de la même année en remplace un autre, et le taux se calcule', () {
    final vNotices = withNotice([vA, vB], const TaxNotice(year: 2025, incomeCents: 1, taxCents: 0));

    expect(vNotices.length, 2);
    expect(vNotices.last.incomeCents, 1);
    expect(vA.ratePercent, closeTo(6.67, 0.01));
    expect(const TaxNotice(year: 2020, incomeCents: 0, taxCents: 5).ratePercent, 0);
  });

  test('les avis se rangent en JSON et un JSON abîmé est écarté', () {
    final vBack = taxNoticesFromJson(taxNoticesToJson([vA, vB]));

    expect(vBack.length, 2);
    expect(vBack.first.year, 2024);
    expect(
      taxNoticesFromJson([
        {'y': 'x'},
        2,
      ]),
      isEmpty,
    );
    expect(taxNoticesFromJson(null), isEmpty);
  });
}
