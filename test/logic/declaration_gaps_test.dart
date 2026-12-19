import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/declaration_gaps.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/tax_receipts.dart';

TaxReceipt receipt(int pYear) =>
    TaxReceipt(id: '$pYear', kind: ReceiptKind.donation, date: DateTime(pYear, 3, 1), cents: 1000);

void main() {
  const vUnit = RentalUnit(id: 'u', name: 'Studio');

  test('un logement sans loyer de l\'année est signalé', () {
    expect(
      declarationGaps(const RentalData(units: [vUnit]), const [], 2026),
      [DeclarationGap.rentsMissing],
    );
    expect(
      declarationGaps(
        const RentalData(
          units: [vUnit],
          rents: [RentalRent(unitId: 'u', year: 2026, cents: 50000)],
        ),
        const [],
        2026,
      ),
      isEmpty,
    );
  });

  test('un loyer à zéro ou d\'une autre année ne compte pas', () {
    const vRental = RentalData(
      units: [vUnit],
      rents: [
        RentalRent(unitId: 'u', year: 2026, cents: 0),
        RentalRent(unitId: 'u', year: 2025, cents: 50000),
      ],
    );

    expect(declarationGaps(vRental, const [], 2026), [DeclarationGap.rentsMissing]);
  });

  test('des reçus l\'an dernier mais aucun cette année sont signalés', () {
    expect(declarationGaps(const RentalData(), [receipt(2025)], 2026), [
      DeclarationGap.receiptsMissing,
    ]);
    expect(declarationGaps(const RentalData(), [receipt(2025), receipt(2026)], 2026), isEmpty);
    expect(declarationGaps(const RentalData(), const [], 2026), isEmpty);
  });
}
