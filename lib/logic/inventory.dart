import 'due.dart';
import 'item.dart';

/// Un appareil de la maison : son âge, ce qu'il a coûté et s'il est assez ancien pour qu'on y pense.
class InventoryRow {
  const InventoryRow({
    required this.item,
    required this.years,
    required this.priceCents,
    required this.old,
  });

  final JalonItem item;

  /// Années entières depuis l'achat.
  final int years;

  /// Prix d'achat noté, en centimes ; nul quand il n'a pas été saisi.
  final int? priceCents;

  /// Vrai quand l'âge atteint le seuil réglé : une raison d'y penser, pas une panne annoncée.
  final bool old;
}

/// Les garanties en cours qui ont une date d'achat, du plus ancien au plus récent, avec l'âge et le
/// prix d'achat. Un appareil de [pMinYears] ans ou plus est marqué ancien.
List<InventoryRow> inventory(Iterable<JalonItem> pItems, DateTime pNow, {required int pMinYears}) {
  final rRows = <InventoryRow>[];
  for (final vItem in pItems) {
    final vBought = vItem.purchased;
    if (vItem.family != DueFamily.warranty || vItem.stopped || vBought == null) {
      continue;
    }
    var vYears = pNow.year - vBought.year;
    if (DateTime(pNow.year, vBought.month, vBought.day).isAfter(pNow)) {
      vYears--;
    }
    if (vYears < 0) {
      vYears = 0;
    }
    rRows.add(
      InventoryRow(
        item: vItem,
        years: vYears,
        priceCents: vItem.amountCents,
        old: vYears >= pMinYears,
      ),
    );
  }
  rRows.sort((pA, pB) => pB.years.compareTo(pA.years));

  return rRows;
}

/// Somme des prix d'achat notés, en centimes ; les appareils sans prix ne comptent pas.
int inventoryTotalCents(Iterable<InventoryRow> pRows) =>
    pRows.fold<int>(0, (pSum, pRow) => pSum + (pRow.priceCents ?? 0));
