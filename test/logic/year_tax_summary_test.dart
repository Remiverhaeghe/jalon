import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/tax_receipts.dart';
import 'package:jalon/logic/year_tax_summary.dart';

void main() {
  test('sans rien, le bilan est vide', () {
    final vSummary = yearTaxSummary(const RentalData(), const [], 0, 2026);

    expect(vSummary.isEmpty, isTrue);
    expect(vSummary.taxable, 0);
    expect(vSummary.microBetter, isFalse);
  });

  test('location vide au micro-foncier : 70 % des loyers imposables', () {
    final vSummary = yearTaxSummary(
      const RentalData(
        units: [RentalUnit(id: 'u', name: 'Studio fictif')],
        rents: [RentalRent(unitId: 'u', year: 2026, cents: 600000)],
      ),
      const [],
      0,
      2026,
    );

    expect(vSummary.rents, 600000);
    expect(vSummary.taxable, 420000);
    expect(vSummary.microBetter, isTrue);
    expect(vSummary.charges, 2000);
    expect(vSummary.isEmpty, isFalse);
  });

  test('de grosses charges font préférer le réel', () {
    final vSummary = yearTaxSummary(
      RentalData(
        units: const [RentalUnit(id: 'u', name: 'Studio fictif')],
        rents: const [RentalRent(unitId: 'u', year: 2026, cents: 600000)],
        expenses: [
          RentalExpense(
            id: 'e',
            unitId: 'u',
            kind: RentalExpenseKind.loanInterest,
            amountCents: 500000,
            paidOn: DateTime(2026, 5, 1),
          ),
        ],
      ),
      const [],
      0,
      2026,
    );

    expect(vSummary.microBetter, isFalse);
    expect(vSummary.charges, 502000);
    expect(vSummary.taxable, 98000);
  });

  test('le meublé compte au micro-BIC, les reçus et l\'acompte s\'additionnent', () {
    final vSummary = yearTaxSummary(
      const RentalData(
        units: [RentalUnit(id: 'm', name: 'Meublé fictif', kind: RentalKind.furnished)],
        rents: [RentalRent(unitId: 'm', year: 2026, cents: 600000)],
      ),
      [
        TaxReceipt(id: 'a', kind: ReceiptKind.donation, date: DateTime(2026, 3, 1), cents: 10000),
        TaxReceipt(id: 'b', kind: ReceiptKind.donation, date: DateTime(2025, 3, 1), cents: 99999),
      ],
      8000,
      2026,
    );

    expect(vSummary.taxable, 300000);
    expect(vSummary.receiptsBenefit, 6600);
    expect(vSummary.installmentPaid, 96000);
  });
}
