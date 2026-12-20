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

  test('les mois sans relevé se comptent jusqu\'au mois dernier', () {
    final vPapers = [_statement('a', 3), _statement('b', 4), _statement('c', 7)];

    final vMissing = missingStatementMonths(vPapers, DateTime(2026, 9, 10));

    expect(vMissing, [DateTime(2026, 5), DateTime(2026, 6), DateTime(2026, 8)]);
    expect(missingStatementMonths(const [], DateTime(2026, 9, 10)), isEmpty);
    expect(missingStatementMonths([_statement('a', 8)], DateTime(2026, 9, 10)), isEmpty);
  });

  test('un relevé du même mois, de la même banque et du même compte est un doublon', () {
    final vPapers = [
      _statement('a', 3, pBank: 'cic'),
      _statement('b', 3, pBank: 'cic'),
      _statement('c', 3, pBank: 'lcl'),
      _statement('d', 4, pBank: 'cic'),
    ];

    expect(duplicateStatementIds(vPapers), {'a', 'b'});
    expect(duplicateStatementIds([vPapers[0], vPapers[1].withAccount('Livret')]), isEmpty);
  });

  test('deux comptes d\'une même banque font deux groupes', () {
    final vGroups = groupPapersByBank([
      _statement('a', 3, pBank: 'cic').withAccount('Livret'),
      _statement('b', 4, pBank: 'cic'),
    ]);

    expect(vGroups.map((pGroup) => pGroup.account), ['', 'Livret']);
    expect(vGroups.last.papers.single.id, 'a');
    expect(_statement('x', 1).withAccount('  ').account, isNull);
    expect(Paper.fromJson(vGroups.last.papers.single.toJson())!.account, 'Livret');
  });

  test('deux fiches de paie du même mois sont un doublon, pas deux factures d\'énergie', () {
    Paper make(String pId, PaperKind pKind, int pMonth) =>
        Paper(id: pId, folderId: 'f', kind: pKind, period: DateTime(2026, pMonth));

    expect(
      duplicatePaperIds([
        make('a', PaperKind.payslip, 3),
        make('b', PaperKind.payslip, 3),
        make('c', PaperKind.payslip, 4),
        make('d', PaperKind.energyBill, 3),
        make('e', PaperKind.energyBill, 3),
      ]),
      {'a', 'b'},
    );
  });

  test('les mois manquants se listent par banque et compte reconnus, sans la banque inconnue', () {
    Paper statement(String pId, DateTime pPeriod, String? pBank, [String? pAccount]) => Paper(
      id: pId,
      folderId: 'f',
      kind: PaperKind.bankStatement,
      period: pPeriod,
      bank: pBank,
      account: pAccount,
    );

    final vMissing = missingByAccount([
      statement('a', DateTime(2026, 8), 'cic', 'Compte joint'),
      statement('b', DateTime(2026, 10), 'cic', 'Compte joint'),
      statement('c', DateTime(2026, 8), 'lcl'),
      statement('d', DateTime(2026, 9), 'lcl'),
      statement('e', DateTime(2026, 8), null),
      statement('f', DateTime(2026, 10), null),
    ], DateTime(2026, 12, 6));

    expect(vMissing.map((pEntry) => '${pEntry.bank.id}|${pEntry.account}'), [
      'lcl|',
      'cic|Compte joint',
    ]);
    expect(vMissing.last.months, [DateTime(2026, 9), DateTime(2026, 11)]);
    expect(vMissing.first.months, [DateTime(2026, 10), DateTime(2026, 11)]);
  });
}
