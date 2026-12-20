import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/paper_banks.dart';
import 'package:jalon/logic/papers.dart';
import 'package:jalon/logic/statement_bank.dart';

Paper _statement(String pId, int pMonth, {String? pBank}) => Paper(
  id: pId,
  folderId: 'f',
  kind: PaperKind.bankStatement,
  period: DateTime(2026, pMonth),
  bank: pBank,
);

void main() {
  test('les relevés se rangent par banque, les plus récents d\'abord, et les autres à part', () {
    final vPapers = [
      _statement('a', 3, pBank: 'cic'),
      Paper(id: 'p', folderId: 'f', kind: PaperKind.payslip, period: DateTime(2026, 3)),
      _statement('b', 5, pBank: 'cic'),
      _statement('c', 4, pBank: 'societe-generale'),
      _statement('d', 6),
      _statement('e', 2, pBank: 'banque-imaginaire'),
    ];

    final vGroups = groupPapersByBank(vPapers);

    expect(vGroups.map((pGroup) => pGroup.bank), [
      null,
      StatementBank.societeGenerale,
      StatementBank.cic,
      StatementBank.unknown,
    ]);
    expect(vGroups[0].papers.single.id, 'p');
    expect(vGroups[2].papers.map((pPaper) => pPaper.id), ['b', 'a']);
    expect(vGroups[3].papers.map((pPaper) => pPaper.id), ['d', 'e']);
  });

  test('sans papier, aucun groupe ; la banque se relit et se retire', () {
    expect(groupPapersByBank(const []), isEmpty);

    final vPaper = _statement('a', 3, pBank: 'cic');

    expect(Paper.fromJson(vPaper.toJson())!.bank, 'cic');
    expect(vPaper.withBank(null).toJson().containsKey('bank'), isFalse);
    expect(StatementBank.fromId('cic'), StatementBank.cic);
    expect(StatementBank.fromId('x'), isNull);
    expect(StatementBank.cic.label, 'CIC');
  });
}
