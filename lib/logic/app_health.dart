/// État de santé de l'appli : ce qui mérite un coup d'œil avant que ça ne coûte quelque chose.
/// Chaque compte est un nombre de choses à regarder ; zéro veut dire que tout va bien.
library;

import 'papers.dart';
import 'retention.dart';
import 'weekly_send.dart';

class AppHealth {
  const AppHealth({
    required this.lastSent,
    required this.daysSinceSent,
    required this.papersWithoutFile,
    required this.papersPastRetention,
    required this.statementsWithoutBank,
    required this.sendReady,
  });

  /// Dernier envoi hebdomadaire réussi ; null s'il n'y en a jamais eu.
  final DateTime? lastSent;
  final int? daysSinceSent;

  /// Papiers notés sans photo ni fichier.
  final int papersWithoutFile;

  /// Papiers dont le délai de conservation est passé.
  final int papersPastRetention;

  /// Relevés de compte dont la banque n'est pas encore connue.
  final int statementsWithoutBank;

  /// L'envoi hebdomadaire est réglé et actif.
  final bool sendReady;

  /// Il y a quelque chose à regarder.
  bool get needsAttention =>
      papersWithoutFile > 0 ||
      papersPastRetention > 0 ||
      statementsWithoutBank > 0 ||
      (sendReady && (daysSinceSent == null || daysSinceSent! >= weeklySendLateDays));
}

/// Santé de l'appli à la date [pNow] d'après la liste des papiers [pPapers] et l'envoi [pSend].
AppHealth appHealth(List<Paper> pAllPapers, WeeklySend pSend, DateTime pNow) {
  final vLast = pSend.lastSent;
  // Les anciennes versions remplacées ne comptent pas
  final pPapers = pAllPapers.where((pPaper) => !pPaper.archived).toList();

  return AppHealth(
    lastSent: vLast,
    daysSinceSent: vLast == null || vLast.isAfter(pNow) ? null : pNow.difference(vLast).inDays,
    papersWithoutFile: pPapers.where((pPaper) => pPaper.proof == null && !pPaper.offloaded).length,
    papersPastRetention: pastRetention(pPapers, pNow).length,
    statementsWithoutBank: pPapers
        .where((pPaper) => pPaper.kind == PaperKind.bankStatement && pPaper.bank == null)
        .length,
    sendReady: pSend.isReady,
  );
}
