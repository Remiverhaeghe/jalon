import 'due.dart';
import 'item.dart';

/// Ce qui manque à un élément pour que ses échéances soient justes.
enum MissingField { amount, period, notice, rhythm, purchased, warrantyMonths }

/// Un élément incomplet et ce qui lui manque.
class IncompleteItem {
  const IncompleteItem({required this.item, required this.missing});

  final JalonItem item;
  final List<MissingField> missing;
}

/// Les éléments en cours auxquels il manque une donnée utile : montant ou rythme pour un abonnement,
/// rythme pour un entretien, durée pour une garantie. Le préavis n'est demandé qu'aux abonnements
/// déjà chiffrés, sans quoi la liste serait trop longue. Un élément arrêté n'est pas signalé.
List<IncompleteItem> incompleteItems(Iterable<JalonItem> pItems) {
  final rFound = <IncompleteItem>[];
  for (final vItem in pItems) {
    if (vItem.stopped) {
      continue;
    }
    final vMissing = <MissingField>[];
    switch (vItem.family) {
      case DueFamily.subscription:
        if (vItem.amountCents == null) {
          vMissing.add(MissingField.amount);
        }
        if (vItem.period == null) {
          vMissing.add(MissingField.period);
        }
        if (vItem.amountCents != null && vItem.noticeDays == null) {
          vMissing.add(MissingField.notice);
        }
      case DueFamily.upkeep:
        if (vItem.everyMonths == null && vItem.everyKm == null) {
          vMissing.add(MissingField.rhythm);
        }
      case DueFamily.warranty:
        if (vItem.purchased == null) {
          vMissing.add(MissingField.purchased);
        }
        if (vItem.warrantyMonths == null) {
          vMissing.add(MissingField.warrantyMonths);
        }
    }
    if (vMissing.isNotEmpty) {
      rFound.add(IncompleteItem(item: vItem, missing: vMissing));
    }
  }

  return rFound;
}
