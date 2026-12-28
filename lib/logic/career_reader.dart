/// Lecture d'un relevé de carrière (Info Retraite) : trimestres requis et enregistrés, points de la
/// retraite complémentaire. Aucun nom, numéro de sécurité sociale ni détail par année n'est gardé.
library;

import 'euro_amount.dart';
import 'tax_notice.dart';

/// Ce que dit un relevé de carrière ; chaque valeur absente reste nulle.
typedef CareerStatement = ({int? required, int? recorded, int? pointsCenti});

final _required = RegExp(r'(\d{2,3})\s+trimestres\s+sont\s+requis');
final _recorded = RegExp(r'(\d{1,3})\s+trimestres\s+enregistres');
final _points = RegExp(r'(\d[\d ]*,\d{2})(?!\d)');

/// Le relevé lu dans [pText] ; null quand rien n'y est reconnu.
CareerStatement? readCareer(String pText) {
  final vText = foldKeepingLayout(pText);
  final vRequired = _required.firstMatch(vText)?.group(1);
  final vRecorded = _recorded.firstMatch(vText)?.group(1);
  int? vPoints;
  final vLines = vText.split('\n');
  final vAt = vLines.indexWhere((pLine) => pLine.contains('total des points'));
  if (vAt >= 0) {
    for (var vIndex = vAt + 1; vIndex < vLines.length && vIndex <= vAt + 3; vIndex++) {
      final vFound = _points.firstMatch(vLines[vIndex])?.group(1);
      vPoints = vFound == null ? null : parseEuroCents(vFound);
      if (vPoints != null) {
        break;
      }
    }
  }
  if (vRequired == null && vRecorded == null && vPoints == null) {
    return null;
  }

  return (
    required: vRequired == null ? null : int.parse(vRequired),
    recorded: vRecorded == null ? null : int.parse(vRecorded),
    pointsCenti: vPoints,
  );
}
