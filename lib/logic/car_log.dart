import 'due.dart';
import 'item.dart';

/// Une ligne du carnet d'entretien : un passage fait, avec ce qu'il a coûté et le kilométrage.
class LogEntry {
  const LogEntry({required this.itemName, required this.date, this.costCents, this.km});

  final String itemName;
  final DateTime date;
  final int? costCents;
  final int? km;
}

/// Le carnet d'un groupe (une voiture, la maison) : les passages du plus récent au plus ancien.
class MaintenanceLog {
  const MaintenanceLog({required this.group, required this.entries});

  final String group;
  final List<LogEntry> entries;

  int get totalCents => entries.fold(0, (pSum, pEntry) => pSum + (pEntry.costCents ?? 0));

  /// Kilomètres parcourus entre le premier et le dernier relevé ; null avec moins de deux relevés.
  int? get kmSpan {
    final vKms = [
      for (final vEntry in entries)
        if (vEntry.km != null) vEntry.km!,
    ]..sort();

    return vKms.length < 2 ? null : vKms.last - vKms.first;
  }
}

/// Noms de groupes qui ont au moins un entretien, par ordre alphabétique.
List<String> groupsWithUpkeep(Iterable<JalonItem> pItems) {
  final vGroups = {
    for (final vItem in pItems)
      if (vItem.family == DueFamily.upkeep && vItem.group.isNotEmpty) vItem.group,
  };

  return vGroups.toList()..sort();
}

/// Carnet d'entretien du groupe [pGroup], d'après l'historique de chaque entretien.
MaintenanceLog maintenanceLog(Iterable<JalonItem> pItems, String pGroup) {
  final vEntries = <LogEntry>[
    for (final vItem in pItems)
      if (vItem.family == DueFamily.upkeep && vItem.group == pGroup)
        for (final vDone in vItem.history)
          LogEntry(
            itemName: vItem.name,
            date: vDone.date,
            costCents: vDone.costCents,
            km: vDone.km,
          ),
  ]..sort((pA, pB) => pB.date.compareTo(pA.date));

  return MaintenanceLog(group: pGroup, entries: vEntries);
}
