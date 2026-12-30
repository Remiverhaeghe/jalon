import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/energy_cheque.dart';

ChequeStatus _status(ChequeBook pBook) =>
    chequeStatus(pPaperId: 'c', pYear: 2025, pAmountCents: 15000, pBook: pBook);

void main() {
  final vOn = DateTime(2025, 11, 20);

  test('sans envoi, le chèque est gris', () {
    expect(_status(const ChequeBook()).light, ChequeLight.notSent);
  });

  test('envoyé au fournisseur : en attente, partiel, puis tout utilisé', () {
    final vSent = const ChequeBook().withSent(
      'c',
      ChequeSent(to: ChequeRecipient.supplier, on: vOn),
    );
    expect(_status(vSent).light, ChequeLight.waiting);

    final vPart = vSent.withDeduction(
      ChequeDeduction(paperId: 'f1', month: DateTime(2025, 12), cents: 6000),
    );
    expect(_status(vPart).light, ChequeLight.partial);
    expect(_status(vPart).usedCents, 6000);

    final vAll = vPart.withDeduction(
      ChequeDeduction(paperId: 'f2', month: DateTime(2026, 1), cents: 9000),
    );
    expect(_status(vAll).light, ChequeLight.used);
  });

  test('une facture de trois ans après ne compte pas, la même facture ne compte qu\'une fois', () {
    final vBook = const ChequeBook()
        .withSent('c', ChequeSent(to: ChequeRecipient.online, on: vOn))
        .withDeduction(ChequeDeduction(paperId: 'f1', month: DateTime(2028, 1), cents: 15000))
        .withDeduction(ChequeDeduction(paperId: 'f2', month: DateTime(2025, 12), cents: 1000))
        .withDeduction(ChequeDeduction(paperId: 'f2', month: DateTime(2025, 12), cents: 2000));

    expect(_status(vBook).usedCents, 2000);
    expect(_status(vBook.withoutDeduction('f2')).light, ChequeLight.waiting);
  });

  test('un envoi à un bailleur ou au combustible n\'est pas contrôlé', () {
    final vBook = const ChequeBook().withSent(
      'c',
      ChequeSent(to: ChequeRecipient.landlord, on: vOn),
    );

    expect(_status(vBook).light, ChequeLight.sentUnchecked);
    expect(_status(vBook.withSent('c', null)).light, ChequeLight.notSent);
  });

  test('le carnet se range et se relit, les entrées invalides sont ignorées', () {
    final vBook = const ChequeBook()
        .withSent('c', ChequeSent(to: ChequeRecipient.fuel, on: vOn))
        .withDeduction(ChequeDeduction(paperId: 'f', month: DateTime(2025, 12), cents: 500))
        .withAmount('c', 15000)
        .withCheck('f', true);

    final vBack = ChequeBook.fromJson(vBook.toJson());

    expect(vBack.sent['c']!.to, ChequeRecipient.fuel);
    expect(vBack.deductions.single.cents, 500);
    expect(vBack.amounts['c'], 15000);
    expect(vBack.checks['f'], isTrue);
    expect(vBack.withCheck('f', null).checks, isEmpty);
    expect(ChequeBook.fromJson('x').sent, isEmpty);
    expect(
      ChequeBook.fromJson({
        'sent': {
          'a': {'to': 'inconnu', 'on': 'x'},
          'b': 3,
        },
        'deductions': [
          {'paper': 1},
          4,
        ],
        'amounts': {'a': 'x', 'b': 5},
      }).sent,
      isEmpty,
    );
    expect(
      ChequeBook.fromJson({
        'amounts': {'a': 'x', 'b': 5},
      }).amounts,
      {'b': 5},
    );
  });
}
