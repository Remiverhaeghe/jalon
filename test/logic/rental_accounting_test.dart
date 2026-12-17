import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/accounting_pdf.dart';
import 'package:jalon/logic/rental.dart';
import 'package:jalon/logic/rental_accounting.dart';
import 'package:jalon/logic/rental_payments.dart';

void main() {
  final vWords = AccountingWords(
    income: 'recette',
    expense: 'dépense',
    rent: 'Loyer',
    charges: 'Provisions sur charges',
    yearRent: (pYear) => 'Loyers de $pYear',
    kindName: (pKind) => pKind.name,
    monthName: (pMonth) => 'Loyer de ${pMonth.month}/${pMonth.year}',
  );
  final vData = RentalData(
    units: const [
      RentalUnit(id: 's', name: 'Studio'),
      RentalUnit(id: 'm', name: 'Maison'),
    ],
    rents: const [RentalRent(unitId: 'm', year: 2026, cents: 900000)],
    payments: [
      RentPayment(
        unitId: 's',
        month: DateTime(2026, 3),
        receivedOn: DateTime(2026, 3, 4),
        rentCents: 52000,
        chargesCents: 4000,
      ),
      RentPayment(
        unitId: 's',
        month: DateTime(2025, 12),
        receivedOn: DateTime(2025, 12, 3),
        rentCents: 52000,
      ),
    ],
    expenses: [
      RentalExpense(
        id: 'e1',
        unitId: 's',
        kind: RentalExpenseKind.repair,
        amountCents: 12040,
        paidOn: DateTime(2026, 2, 10),
        label: 'Plombier; fuite',
        proof: 'e1.jpg',
      ),
      RentalExpense(
        id: 'e2',
        unitId: 'm',
        kind: RentalExpenseKind.propertyTax,
        amountCents: 85000,
        paidOn: DateTime(2026, 10, 15),
      ),
    ],
  );

  test('les lignes suivent les logements puis les dates, recettes et dépenses signées', () {
    final vRows = accountingRows(vData, 2026, vWords);

    expect(
      [for (final vRow in vRows) '${vRow.unit} ${vRow.nature} ${vRow.cents}'],
      [
        'Studio repair -12040',
        'Studio Loyer 52000',
        'Studio Provisions sur charges 4000',
        'Maison Loyer 900000',
        'Maison propertyTax -85000',
      ],
    );
    expect(vRows[1].label, 'Loyer de 3/2026');
    // Sans loyers du mois, le loyer de l'année se range au 31 décembre, après la taxe foncière
    expect(vRows[4].label, 'Loyers de 2026');
    expect(vRows[4].date, DateTime(2026, 12, 31));
    expect(vRows.first.proof, 'e1.jpg');
  });

  test('les totaux donnent recettes, dépenses et solde', () {
    final vStudio = accountingRows(vData, 2026, vWords).where((pRow) => pRow.unitId == 's');
    final vTotals = accountingTotals(vStudio);

    expect(vTotals.income, 56000);
    expect(vTotals.expense, 12040);
    expect(vTotals.balance, 43960);
  });

  test('le CSV est lisible par un tableur et nomme la facture jointe', () {
    final vCsv = accountingCsv(accountingRows(vData, 2026, vWords), vWords);
    final vLines = vCsv.trim().split('\n');

    expect(vLines.first, 'date;logement;sens;nature;libelle;montant;facture');
    expect(
      vLines[1],
      '2026-02-10;Studio;dépense;repair;"Plombier; fuite";-120,40;2026-02-10 Studio 1.jpg',
    );
    expect(vLines[2], '2026-03-04;Studio;recette;Loyer;Loyer de 3/2026;520,00;');
    expect(vLines, hasLength(6));
  });

  test('montants et noms de facture', () {
    expect(accountingAmount(0), '0,00');
    expect(accountingAmount(-3840), '-38,40');
    final vRow = AccountingRow(
      date: DateTime(2026, 1, 5),
      unitId: 'x',
      unit: 'T2 / rue: Haute',
      income: false,
      nature: 'repair',
      label: '',
      cents: -100,
      proof: 'abc',
    );
    expect(invoiceName(vRow, 7), '2026-01-05 T2   rue  Haute 7');
  });

  test('une facture reste attachée à la dépense dans la sauvegarde', () {
    final vBack = RentalData.fromJson(vData.toJson());

    expect(vBack.expenses.first.proof, 'e1.jpg');
    expect(vBack.expenses.last.proof, isNull);
  });

  test('le dossier PDF est chiffré et garde les factures', () async {
    // Image PNG d'un pixel
    final vPng = base64Decode(
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==',
    );
    final vBytes = await buildAccountingPdf(
      pTitle: 'Comptes 2026',
      pLines: const ['# Studio', 'ligne', ''],
      pInvoices: [
        AccountingInvoice('2026-02-10 Studio 1.png', vPng),
        AccountingInvoice('2026-03-01 Studio 2.pdf', Uint8List.fromList(utf8.encode('%PDF-1.4'))),
      ],
      pPassword: 'motdepasse',
    );
    final vText = latin1.decode(vBytes);

    expect(vText.startsWith('%PDF'), isTrue);
    expect(vText, contains('/Encrypt'));
    expect(AccountingInvoice('a.PDF', Uint8List(0)).isPdf, isTrue);
  });

  test('sans mot de passe, le dossier n\'est pas chiffré', () async {
    final vText = latin1.decode(await buildAccountingPdf(pTitle: 'Comptes', pLines: const []));

    expect(vText, isNot(contains('/Encrypt')));
  });
}
