import 'package:flutter_test/flutter_test.dart';
import 'package:jalon/logic/due.dart';
import 'package:jalon/logic/invoice_fill.dart';
import 'package:jalon/logic/invoice_reader.dart';

void main() {
  final vGuess = InvoiceGuess(
    date: DateTime(2026, 11, 4),
    amountCents: 3840,
    vendor: 'Fibre Exemple',
  );

  test('un abonnement prend le fournisseur pour nom et le montant', () {
    final vFill = invoiceFill(DueFamily.subscription, vGuess);

    expect(vFill.name, 'Fibre Exemple');
    expect(vFill.amountCents, 3840);
    expect(vFill.date, isNull);
    expect(vFill.noteLine, isNull);
    expect(vFill.isEmpty, isFalse);
  });

  test('un entretien prend la date du passage, le fournisseur va dans la note', () {
    final vFill = invoiceFill(DueFamily.upkeep, vGuess);

    expect(vFill.name, isNull);
    expect(vFill.amountCents, isNull);
    expect(vFill.date, DateTime(2026, 11, 4));
    expect(vFill.noteLine, 'Fibre Exemple');
  });

  test('une garantie prend la date d\'achat et le prix', () {
    final vFill = invoiceFill(DueFamily.warranty, vGuess);

    expect(vFill.name, isNull);
    expect(vFill.amountCents, 3840);
    expect(vFill.date, DateTime(2026, 11, 4));
    expect(vFill.noteLine, 'Fibre Exemple');
  });

  test('une lecture vide ne remplit rien', () {
    for (final vFamily in DueFamily.values) {
      expect(invoiceFill(vFamily, const InvoiceGuess()).isEmpty, isTrue);
    }
  });

  test('un abonnement sans fournisseur ni montant ne prend pas la date', () {
    expect(invoiceFill(DueFamily.subscription, InvoiceGuess(date: DateTime(2026))).isEmpty, isTrue);
  });
}
