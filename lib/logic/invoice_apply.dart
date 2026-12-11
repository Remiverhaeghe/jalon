import 'due.dart';
import 'invoice_reader.dart';
import 'item.dart';

/// Ce que la lecture [pGuess] changerait sur [pItem] : le montant d'un abonnement, la date d'achat
/// d'une garantie, un passage daté et chiffré pour un entretien. Le fournisseur rejoint la note
/// s'il n'y figure pas déjà. Rend [pItem] tel quel quand la lecture n'apporte rien.
JalonItem applyInvoice(JalonItem pItem, InvoiceGuess pGuess) {
  final vDate = pGuess.date;
  final vAmount = pGuess.amountCents;
  final vVendor = pGuess.vendor;
  var rItem = pItem;
  switch (pItem.family) {
    case DueFamily.subscription:
      if (vAmount != null) {
        rItem = rItem.copyWith(amountCents: vAmount);
      }
    case DueFamily.warranty:
      if (vDate != null) {
        rItem = rItem.copyWith(purchased: vDate);
      }
    case DueFamily.upkeep:
      if (vDate != null) {
        rItem = rItem.copyWith(
          history: [
            ...rItem.history,
            DoneEntry(date: vDate, costCents: vAmount),
          ],
        );
      }
  }
  if (vVendor != null && !rItem.note.contains(vVendor)) {
    rItem = rItem.copyWith(note: rItem.note.isEmpty ? vVendor : '${rItem.note}\n$vVendor');
  }

  return rItem;
}
