import 'due.dart';
import 'invoice_reader.dart';

/// Ce qu'une facture photographiée remplit dans le formulaire d'un nouvel élément ; un champ reste
/// null quand la lecture ne le donne pas ou qu'il ne sert pas à cette famille.
class InvoiceFill {
  const InvoiceFill({this.name, this.amountCents, this.date, this.noteLine});

  /// Nom de l'élément : le fournisseur, pour un abonnement seulement.
  final String? name;
  final int? amountCents;

  /// Date d'achat d'une garantie, ou du passage d'un entretien.
  final DateTime? date;

  /// Ligne à ajouter à la note : le fournisseur, quand il n'est pas déjà le nom.
  final String? noteLine;

  bool get isEmpty => name == null && amountCents == null && date == null && noteLine == null;
}

/// Répartit la lecture [pGuess] selon la famille : un abonnement prend le fournisseur pour nom et
/// le montant ; un entretien la date du passage ; une garantie la date d'achat et le prix. Le
/// fournisseur d'un entretien ou d'une garantie va dans la note.
InvoiceFill invoiceFill(DueFamily pFamily, InvoiceGuess pGuess) {
  final rFill = switch (pFamily) {
    DueFamily.subscription => InvoiceFill(name: pGuess.vendor, amountCents: pGuess.amountCents),
    DueFamily.upkeep => InvoiceFill(date: pGuess.date, noteLine: pGuess.vendor),
    DueFamily.warranty => InvoiceFill(
      date: pGuess.date,
      amountCents: pGuess.amountCents,
      noteLine: pGuess.vendor,
    ),
  };

  return rFill;
}
