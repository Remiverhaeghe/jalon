import 'dart:async';

import 'activity_log.dart';

/// Lance [pTask] sans l'attendre et note son échec (contexte et type d'erreur, jamais le message)
/// dans le journal de l'appli, au lieu de le laisser remonter sans dire d'où il vient. Ne lève
/// jamais.
void fireAndLog(String pContext, Future<Object?> pTask) {
  unawaited(_watch(pContext, pTask));
}

Future<void> _watch(String pContext, Future<Object?> pTask) async {
  try {
    await pTask;
  } on Object catch (pError) {
    try {
      noteActivity('erreurs', '$pContext : ${pError.runtimeType}', pLevel: LogLevel.error);
    } on Object {
      // Le journal ne doit jamais faire échouer ce qu'il note
    }
  }
}
