import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/energy_cheque.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/papers_dashboard.dart';

Paper _paper(String pId, PaperKind pKind) =>
    Paper(id: pId, folderId: 'f', kind: pKind, period: DateTime(2026, 11));

void main() {
  test('sans rien à faire, tout est vert', () {
    final vCounts = dashboardCounts(
      pPapers: [_paper('a', PaperKind.energyBill)],
      pBook: const ChequeBook(),
      pMissing: 0,
      pTodos: 0,
    );

    expect(vCounts.allGood, isTrue);
  });

  test('les factures fausses et les chèques à suivre se comptent', () {
    final vBook = const ChequeBook()
        .withCheck('a', false)
        .withCheck('b', true)
        .withAmount('c1', 10000)
        .withAmount('c2', 10000)
        .withAmount('c3', 10000)
        .withSent('c2', ChequeSent(to: ChequeRecipient.supplier, on: DateTime(2026, 11)))
        .withSent('c3', ChequeSent(to: ChequeRecipient.fuel, on: DateTime(2026, 11)));

    final vCounts = dashboardCounts(
      pPapers: [
        _paper('a', PaperKind.energyBill),
        _paper('b', PaperKind.energyBill),
        _paper('c1', PaperKind.energyCheque),
        _paper('c2', PaperKind.energyCheque),
        _paper('c3', PaperKind.energyCheque),
        _paper('x', PaperKind.energyCheque),
      ],
      pBook: vBook,
      pMissing: 2,
      pTodos: 3,
    );

    expect(vCounts.billsToCheck, 1);
    expect(vCounts.chequesOpen, 2);
    expect(vCounts.missing, 2);
    expect(vCounts.todos, 3);
    expect(vCounts.allGood, isFalse);
  });
}
