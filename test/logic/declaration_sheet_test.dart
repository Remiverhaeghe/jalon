import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/declaration_sheet.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/tax_receipts.dart';

void main() {
  RentalData data({RentalKind kind = RentalKind.unfurnished, int rent = 600000}) => RentalData(
    units: [RentalUnit(id: 'u', name: 'Studio fictif', kind: kind)],
    rents: [RentalRent(unitId: 'u', year: 2026, cents: rent)],
    expenses: [
      RentalExpense(
        id: 'e',
        unitId: 'u',
        kind: RentalExpenseKind.insurance,
        amountCents: 30000,
        paidOn: DateTime(2026, 3, 1),
      ),
    ],
  );

  Map<String, int> byCode(List<DeclarationBox> pBoxes) => {
    for (final vBox in pBoxes) vBox.code: vBox.cents,
  };

  test('sans logement ni reçu, aucune case', () {
    expect(declarationBoxes(const RentalData(), const [], 2026), isEmpty);
  });

  test('location vide : lignes de la 2044, report sur la 2042 et micro-foncier', () {
    final vCodes = byCode(declarationBoxes(data(), const [], 2026));

    expect(vCodes['211'], 600000);
    expect(vCodes['222'], 2000);
    expect(vCodes['223'], 30000);
    expect(vCodes['4BA'], 600000 - 2000 - 30000);
    expect(vCodes['4BE'], 600000);
    expect(vCodes.containsKey('4BC'), isFalse);
    expect(vCodes.containsKey('224'), isFalse);
  });

  test('au-delà de 15 000 € de loyers, plus de case 4BE', () {
    final vCodes = byCode(declarationBoxes(data(rent: 1600000), const [], 2026));

    expect(vCodes.containsKey('4BE'), isFalse);
    expect(vCodes['211'], 1600000);
  });

  test('un déficit donne les cases 4BC et 4BB', () {
    final vData = RentalData(
      units: const [RentalUnit(id: 'u', name: 'Studio fictif')],
      rents: const [RentalRent(unitId: 'u', year: 2026, cents: 100000)],
      expenses: [
        RentalExpense(
          id: 'e',
          unitId: 'u',
          kind: RentalExpenseKind.repair,
          amountCents: 1500000,
          paidOn: DateTime(2026, 5, 1),
        ),
      ],
    );
    final vCodes = byCode(declarationBoxes(vData, const [], 2026));

    expect(vCodes['4BC'], 1070000);
    expect(vCodes['4BB'], greaterThan(0));
    expect(vCodes.containsKey('4BA'), isFalse);
  });

  test('location meublée : recettes en 5ND tant que le micro-BIC est possible', () {
    final vBoxes = declarationBoxes(data(kind: RentalKind.furnished), const [], 2026);

    expect(byCode(vBoxes)['5ND'], 600000);
    expect(vBoxes.single.form, DeclarationForm.f2042c);
    expect(
      declarationBoxes(data(kind: RentalKind.furnished, rent: 8000000), const [], 2026),
      isEmpty,
    );
  });

  test('les reçus donnent la dépense retenue après plafond', () {
    final vReceipts = [
      TaxReceipt(
        id: 'a',
        kind: ReceiptKind.donation,
        date: DateTime(2026, 6, 1),
        cents: 10000,
        label: '',
        ownerId: '',
      ),
      TaxReceipt(
        id: 'b',
        kind: ReceiptKind.homeHelp,
        date: DateTime(2026, 7, 1),
        cents: 1500000,
        label: '',
        ownerId: '',
      ),
      TaxReceipt(
        id: 'c',
        kind: ReceiptKind.donation,
        date: DateTime(2025, 7, 1),
        cents: 99900,
        label: '',
        ownerId: '',
      ),
    ];
    final vBoxes = declarationBoxes(const RentalData(), vReceipts, 2026);
    final vCodes = byCode(vBoxes);

    expect(vCodes['7UF'], 10000);
    expect(vCodes['7DB'], 1200000);
    expect(vCodes.containsKey('7GA'), isFalse);
    expect(vBoxes.every((pBox) => pBox.form == DeclarationForm.f2042), isTrue);
  });

  test('les salaires viennent du net imposable cumulé du dernier bulletin de l\'année', () {
    final vPayslips = [
      PayslipFacts(period: DateTime(2026, 11), yearTaxableCents: 3000000),
      PayslipFacts(period: DateTime(2026, 12), yearTaxableCents: 3300000),
      PayslipFacts(period: DateTime(2027, 1), yearTaxableCents: 280000),
      PayslipFacts(period: DateTime(2026, 5)),
    ];

    expect(declaredSalaryCents(vPayslips, 2026), 3300000);
    expect(declaredSalaryCents(vPayslips, 2025), 0);

    final vBoxes = declarationBoxes(
      const RentalData(),
      const [],
      2026,
      pSalaryCents: declaredSalaryCents(vPayslips, 2026),
    );

    expect(vBoxes.single.code, '1AJ');
    expect(vBoxes.single.form, DeclarationForm.f2042);
    expect(vBoxes.single.cents, 3300000);
  });
}
