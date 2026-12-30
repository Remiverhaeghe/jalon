import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/pdf_split.dart';

void main() {
  test('trois papiers de sortes différentes à la suite donnent trois coupures', () {
    final vRuns = splitPages([
      'Bulletin de paie novembre 2026',
      'Facture EDF électricité 120 kWh',
      'Quittance de loyer de novembre 2026',
    ]);

    expect(vRuns.map((pRun) => (pRun.first, pRun.last, pRun.kind)), [
      (0, 0, PaperKind.payslip),
      (1, 1, PaperKind.energyBill),
      (2, 2, PaperKind.rentReceipt),
    ]);
  });

  test('une page 2/2 reste avec sa première page, même si elle cite une autre sorte', () {
    final vRuns = splitPages([
      'Bulletin de paie novembre 2026 page 1/2',
      'Détail sur la facture EDF électricité page 2/2',
      'Quittance de loyer de novembre 2026',
    ]);

    expect(vRuns.map((pRun) => (pRun.first, pRun.last)), [(0, 1), (2, 2)]);
  });

  test('deux bulletins de suite se coupent à la page 1 du second', () {
    final vRuns = splitPages([
      'Bulletin de paie octobre 2026 page 1/2',
      'Cotisations salariales page 2/2',
      'Bulletin de paie novembre 2026 page 1/2',
      'Cotisations salariales page 2/2',
    ]);

    expect(vRuns.map((pRun) => (pRun.first, pRun.last, pRun.kind)), [
      (0, 1, PaperKind.payslip),
      (2, 3, PaperKind.payslip),
    ]);
  });

  test('une page blanche ou sans sorte reconnue se rattache à la précédente', () {
    final vRuns = splitPages([
      'Facture EDF électricité 120 kWh',
      '',
      'Merci de votre confiance, à bientôt',
      'Bulletin de paie novembre 2026',
    ]);

    expect(vRuns.map((pRun) => (pRun.first, pRun.last)), [(0, 2), (3, 3)]);
  });

  test('des pages sans sorte avant le premier papier reconnu se joignent à lui', () {
    final vRuns = splitPages([
      '',
      'Page de garde sans mot connu',
      'Bulletin de paie novembre 2026',
    ]);

    expect(vRuns, hasLength(1));
    expect(vRuns.single.kind, PaperKind.payslip);
    expect((vRuns.single.first, vRuns.single.last), (0, 2));
  });

  test('aucune page, une seule page : pas de coupure inventée', () {
    expect(splitPages(const []), isEmpty);
    expect(splitPages(['Bulletin de paie']).single.last, 0);
  });
}
