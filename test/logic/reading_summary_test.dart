import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/invoice_reader.dart';
import 'package:jalon/logic/paper_reader.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/payslips.dart';
import 'package:jalon/logic/reading_summary.dart';
import 'package:jalon/logic/work_contract.dart';

ReadingField _field(ReadingFinding pOne) => pOne.field;

void main() {
  test('un bulletin lu donne ses montants, pas plus', () {
    final vReading = PaperReading(
      kind: PaperKind.payslip,
      payslip: PayslipFacts(
        period: DateTime(2026, 11),
        grossCents: 250000,
        netCents: 190000,
        bonusCents: 5000,
      ),
    );

    final vFindings = readingFindings(vReading, const InvoiceGuess());

    expect(vFindings.map(_field), [
      ReadingField.payslipGross,
      ReadingField.payslipNet,
      ReadingField.payslipBonus,
    ]);
    expect(vFindings.first.cents, 250000);
    expect(readingReliability(vReading, vFindings), Reliability.sure);
  });

  test('un contrat lu donne type, essai, préavis, salaire et heures', () {
    final vFindings = readingFindings(
      const PaperReading(
        kind: PaperKind.employmentContract,
        workContract: WorkContract(
          type: ContractType.cdd,
          trialMonths: 2,
          noticeMonths: 1,
          monthlyGrossCents: 200000,
          weeklyHours: 35,
        ),
      ),
      const InvoiceGuess(),
    );

    expect(vFindings.map(_field), [
      ReadingField.contractType,
      ReadingField.contractTrial,
      ReadingField.contractNotice,
      ReadingField.contractSalary,
      ReadingField.contractHours,
    ]);
    expect(vFindings.first.text, 'CDD');
  });

  test('fournisseur, montant et date d\'une facture viennent de la devinette', () {
    final vFindings = readingFindings(
      const PaperReading(),
      InvoiceGuess(date: DateTime(2026, 3, 4), amountCents: 4200, vendor: 'Fournisseur test'),
    );

    expect(vFindings.map(_field), [
      ReadingField.invoiceVendor,
      ReadingField.invoiceAmount,
      ReadingField.invoiceDate,
    ]);
  });

  test('la fiabilité : sûre, partielle ou aucune', () {
    const vNothing = PaperReading();
    const vKindOnly = PaperReading(kind: PaperKind.other);

    expect(readingReliability(vNothing, const []), Reliability.none);
    expect(readingReliability(vKindOnly, const []), Reliability.partial);
    expect(
      readingReliability(vNothing, const [ReadingFinding(ReadingField.person, text: 'Nom test')]),
      Reliability.partial,
    );
  });
}
