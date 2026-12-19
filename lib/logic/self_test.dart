/// « Tout tester » : de petites vérifications de ce dont l'appli a besoin, dont le résultat est
/// aussi noté dans le journal.
library;

import 'activity_log.dart';

/// Une vérification : un identifiant (le texte affiché est choisi par l'écran) et ce qu'elle fait.
/// Elle rend un détail court quand tout va bien, ou lève une exception.
class SelfCheck {
  const SelfCheck(this.id, this.run);

  final String id;
  final Future<String> Function() run;
}

/// Résultat d'une vérification.
class SelfResult {
  const SelfResult({required this.id, required this.ok, required this.detail});

  final String id;
  final bool ok;
  final String detail;
}

/// Lance chaque vérification l'une après l'autre. Une exception ne coupe pas les suivantes : elle
/// est notée (son type seulement) comme un échec.
Future<List<SelfResult>> runSelfTest(List<SelfCheck> pChecks) async {
  final vSpan = startSpan('test', 'Tout tester');
  final rResults = <SelfResult>[];
  for (final vCheck in pChecks) {
    try {
      final vDetail = await vCheck.run();
      rResults.add(SelfResult(id: vCheck.id, ok: true, detail: vDetail));
      vSpan.note('${vCheck.id} : ok, $vDetail');
    } on Object catch (pError) {
      rResults.add(SelfResult(id: vCheck.id, ok: false, detail: pError.runtimeType.toString()));
      vSpan.note('${vCheck.id} : échec, ${pError.runtimeType}', pLevel: LogLevel.error);
    }
  }
  final vFailed = rResults.where((pResult) => !pResult.ok).length;
  vSpan.end(
    vFailed == 0 ? 'tout va bien' : '$vFailed échec(s)',
    pLevel: vFailed == 0 ? LogLevel.info : LogLevel.warning,
  );

  return rResults;
}
