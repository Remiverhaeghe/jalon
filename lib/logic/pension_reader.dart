/// Lecture d'une estimation retraite (Info Retraite) : pour chaque âge de départ proposé, le nombre
/// de trimestres et le montant brut mensuel indicatif. Ni nom, ni numéro, ni détail par régime.
library;

import 'euro_amount.dart';
import 'tax_notice.dart';

/// Un départ possible : l'âge, les trimestres validés à cette date et le brut mensuel en centimes.
typedef PensionScenario = ({int age, int? quarters, int grossCents});

final _age = RegExp(r'depart a (\d{2}) ans');
final _quarters = RegExp(r'avec (\d{2,3}) trimestres');
final _gross = RegExp(r'(\d[\d ]*,\d{2})\s*€\s*bruts par mois');

/// Les départs de la synthèse (première page) ; vide quand rien n'est reconnu.
List<PensionScenario> readPension(String pText) {
  final vLines = foldKeepingLayout(pText).split('\n');
  final vAt = vLines.indexWhere((pLine) => _age.hasMatch(pLine));
  if (vAt < 0) {
    return const [];
  }
  final vAges = [for (final vMatch in _age.allMatches(vLines[vAt])) int.parse(vMatch.group(1)!)];
  var vQuarters = <int>[];
  var vGross = <int?>[];
  for (var vIndex = vAt + 1; vIndex < vLines.length && vIndex <= vAt + 6; vIndex++) {
    if (vQuarters.isEmpty) {
      vQuarters = [for (final vMatch in _quarters.allMatches(vLines[vIndex])) int.parse(vMatch.group(1)!)];
    }
    if (vGross.isEmpty) {
      vGross = [
        for (final vMatch in _gross.allMatches(vLines[vIndex])) parseEuroCents(vMatch.group(1)!),
      ];
    }
  }
  if (vGross.length != vAges.length) {
    return const [];
  }

  return [
    for (var vIndex = 0; vIndex < vAges.length; vIndex++)
      if (vGross[vIndex] case final int vCents)
        (
          age: vAges[vIndex],
          quarters: vQuarters.length == vAges.length ? vQuarters[vIndex] : null,
          grossCents: vCents,
        ),
  ];
}
