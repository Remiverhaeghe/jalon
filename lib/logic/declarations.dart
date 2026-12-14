import 'item.dart';

/// Une déclaration trimestrielle faite : le premier mois du trimestre couvert, le total des
/// ressources déclarées (en centimes) et le jour où elle a été faite.
class DeclarationRecord {
  const DeclarationRecord({
    required this.firstMonth,
    required this.totalCents,
    required this.doneOn,
  });

  final DateTime firstMonth;
  final int totalCents;
  final DateTime doneOn;

  Map<String, Object?> toJson() => {
    'first': dateToJson(firstMonth),
    'total': totalCents,
    'done': dateToJson(doneOn),
  };

  static DeclarationRecord? fromJson(Object? pJson) {
    if (pJson is! Map<String, Object?>) {
      return null;
    }
    final vFirst = dateFromJson(pJson['first']);
    final vDone = dateFromJson(pJson['done']);
    final vTotal = pJson['total'];
    if (vFirst == null || vDone == null || vTotal is! int) {
      return null;
    }

    return DeclarationRecord(
      firstMonth: DateTime(vFirst.year, vFirst.month),
      totalCents: vTotal,
      doneOn: vDone,
    );
  }
}

/// Liste relue d'un réglage, du plus récent au plus ancien ; une entrée abîmée est ignorée et un
/// trimestre n'est gardé qu'une fois (la dernière lue).
List<DeclarationRecord> declarationsFromJson(Object? pJson) {
  final vByMonth = <DateTime, DeclarationRecord>{};
  if (pJson is List) {
    for (final vRaw in pJson) {
      if (DeclarationRecord.fromJson(vRaw) case final DeclarationRecord vRecord) {
        vByMonth[vRecord.firstMonth] = vRecord;
      }
    }
  }

  return vByMonth.values.toList()..sort((pA, pB) => pB.firstMonth.compareTo(pA.firstMonth));
}

List<Object?> declarationsToJson(List<DeclarationRecord> pRecords) => [
  for (final vRecord in pRecords) vRecord.toJson(),
];
