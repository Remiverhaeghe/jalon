import 'agenda.dart';
import 'due.dart';
import 'item.dart';

/// Entoure une cellule de guillemets quand elle contient un séparateur, un guillemet ou un
/// saut de ligne, et neutralise les formules des tableurs (=, +, -, @ en tête).
String csvCell(String pValue) {
  var rValue = pValue;
  if (rValue.isNotEmpty && '=+-@'.contains(rValue[0])) {
    rValue = "'$rValue";
  }
  if (rValue.contains(RegExp('[;"\n\r]'))) {
    rValue = '"${rValue.replaceAll('"', '""')}"';
  }

  return rValue;
}

String _day(DateTime? pDate) => pDate == null ? '' : dateToJson(pDate);

String _euros(int? pCents) {
  if (pCents == null) {
    return '';
  }
  final vAbs = pCents.abs();
  final vCents = (vAbs % 100).toString().padLeft(2, '0');

  return '${pCents < 0 ? '-' : ''}${vAbs ~/ 100},$vCents';
}

/// Tous les éléments en CSV (séparateur point-virgule, montants à la virgule) pour un tableur :
/// famille, nom, montant, rythme, prochaine échéance, arrêté.
String exportCsv(Iterable<JalonItem> pItems) {
  const vHeader = ['famille', 'nom', 'montant', 'rythme', 'echeance', 'arrete', 'note'];
  final rLines = <String>[vHeader.join(';')];
  for (final vItem in pItems) {
    final vNext = switch (vItem.family) {
      DueFamily.subscription => vItem.renewal,
      DueFamily.upkeep => nextMaintenance(vItem),
      DueFamily.warranty => warrantyEnd(vItem),
    };
    final vRhythm = switch (vItem.family) {
      DueFamily.subscription => vItem.period?.name ?? '',
      DueFamily.upkeep => vItem.everyMonths == null ? '' : '${vItem.everyMonths} mois',
      DueFamily.warranty => vItem.warrantyMonths == null ? '' : '${vItem.warrantyMonths} mois',
    };
    rLines.add(
      [
        vItem.family.name,
        vItem.name,
        _euros(vItem.amountCents),
        vRhythm,
        _day(vNext),
        vItem.stopped ? 'oui' : 'non',
        vItem.note,
      ].map(csvCell).join(';'),
    );
  }

  return rLines.join('\n');
}
