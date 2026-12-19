import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/tax_receipts.dart';

TaxReceipt receipt(ReceiptKind pKind, DateTime pDate, int pCents, {String pId = 'x'}) =>
    TaxReceipt(id: pId, kind: pKind, date: pDate, cents: pCents, label: 'Asso', ownerId: 'paul');

void main() {
  test('un reçu s\'écrit et se relit, un reçu abîmé est ignoré', () {
    final vReceipt = receipt(ReceiptKind.donation, DateTime(2026, 5, 3), 5000);

    final vBack = receiptsFromJson(receiptsToJson([vReceipt]));

    expect(vBack.single.kind, ReceiptKind.donation);
    expect(vBack.single.date, DateTime(2026, 5, 3));
    expect(vBack.single.cents, 5000);
    expect(vBack.single.label, 'Asso');
    expect(vBack.single.ownerId, 'paul');
    expect(
      receiptsFromJson([
        {'id': 'a', 'kind': 'inconnu', 'date': '2026-01-01', 'cents': 1},
        {'id': 'b', 'kind': 'donation', 'date': '2026-01-01', 'cents': 0},
        'bruit',
      ]),
      isEmpty,
    );
    expect(receiptsFromJson(null), isEmpty);
    expect(
      TaxReceipt(id: 'z', kind: ReceiptKind.homeHelp, date: DateTime(2026), cents: 1).toJson(),
      {'id': 'z', 'kind': 'homeHelp', 'date': '2026-01-01', 'cents': 1},
    );
  });

  test('les totaux sont de l\'année demandée, trois familles toujours présentes', () {
    final vTotals = receiptTotals([
      receipt(ReceiptKind.donation, DateTime(2026, 1, 5), 3000),
      receipt(ReceiptKind.donation, DateTime(2026, 12, 20), 2000),
      receipt(ReceiptKind.donation, DateTime(2025, 12, 20), 9900),
    ], 2026);

    expect(vTotals.map((v) => v.kind), ReceiptKind.values);
    expect(vTotals.first.count, 2);
    expect(vTotals.first.spentCents, 5000);
    expect(vTotals.last.count, 0);
  });

  test('le plafond retient une part de la dépense et le taux donne l\'avantage', () {
    expect(const ReceiptTotal(ReceiptKind.donation, 1, 10000).benefitCents, 6600);
    expect(const ReceiptTotal(ReceiptKind.homeHelp, 1, 1500000).keptCents, 1200000);
    expect(const ReceiptTotal(ReceiptKind.homeHelp, 1, 1500000).benefitCents, 600000);
    expect(const ReceiptTotal(ReceiptKind.childcare, 1, 400000).benefitCents, 175000);
    expect(const ReceiptTotal(ReceiptKind.childcare, 1, 100001).benefitCents, 50000);
    expect(ReceiptKind.childcare.box, '7GA');
  });
  test('une famille notée l\'an dernier et pas cette année est signalée', () {
    TaxReceipt receipt(ReceiptKind pKind, int pYear) =>
        TaxReceipt(id: '$pKind$pYear', kind: pKind, date: DateTime(pYear, 5, 1), cents: 1000);
    final vReceipts = [
      receipt(ReceiptKind.donation, 2025),
      receipt(ReceiptKind.homeHelp, 2025),
      receipt(ReceiptKind.homeHelp, 2026),
    ];

    expect(missingReceiptKinds(vReceipts, 2026), [ReceiptKind.donation]);
    expect(missingReceiptKinds(vReceipts, 2025), isEmpty);
    expect(missingReceiptKinds(const [], 2026), isEmpty);
  });
  test('le rappel tombe le 15 décembre, cette année ou la suivante', () {
    expect(nextReceiptsReminder(DateTime(2026, 6, 1)), DateTime(2026, 12, 15));
    expect(nextReceiptsReminder(DateTime(2026, 12, 15, 18)), DateTime(2026, 12, 15));
    expect(nextReceiptsReminder(DateTime(2026, 12, 16)), DateTime(2027, 12, 15));
  });

  test('le rappel est un entretien annuel placé pour tomber sur le 15 décembre', () {
    final vItem = receiptsReminder(
      pId: 'r',
      pName: 'Reçus',
      pNote: 'Note',
      pNow: DateTime(2026, 12, 19),
    );

    expect(vItem.family, DueFamily.upkeep);
    expect(vItem.everyMonths, 12);
    expect(vItem.remindDays, [30, 7]);
    expect(vItem.history.single.date, DateTime(2026, 12, 15));
  });
}
