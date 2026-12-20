import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/app_health.dart';
import '../logic/papers.dart';
import '../logic/weekly_send.dart';
import '../state/papers_controller.dart';
import '../storage/weekly_send_store.dart';

/// Santé de l'appli : dernier envoi vers le PC, papiers sans fichier, papiers à jeter et relevés sans
/// banque, avec un mot clair sur ce qui va bien.
class AppHealthScreen extends StatelessWidget {
  const AppHealthScreen({super.key, required this.now, this.papers, this.weeklySend});

  final DateTime now;
  final PapersController? papers;
  final WeeklySendStore? weeklySend;

  Widget _row(
    AppLocalizations pTexts, {
    required Key pKey,
    required String pText,
    required bool pOk,
  }) => ListTile(
    key: pKey,
    leading: Icon(
      pOk ? Icons.check_circle_outline : Icons.warning_amber_outlined,
      color: pOk ? null : Colors.orange,
    ),
    title: Text(pText),
  );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.appHealthTitle)),
      body: FutureBuilder<WeeklySend>(
        future: weeklySend?.load() ?? Future.value(const WeeklySend()),
        builder: (pBuilder, pSnapshot) {
          final vSend = pSnapshot.data;
          if (vSend == null) {
            return const Center(child: CircularProgressIndicator());
          }

          return ListenableBuilder(
            listenable: Listenable.merge([?papers]),
            builder: (pContext, _) {
              final vHealth = appHealth(papers?.data ?? const PaperData(), vSend, now);
              final vDays = vHealth.daysSinceSent;

              return ListView(
                children: [
                  _row(
                    vTexts,
                    pKey: const Key('health-send'),
                    pText: !vHealth.sendReady
                        ? vTexts.appHealthSendOff
                        : vDays == null
                        ? vTexts.appHealthSendNever
                        : vTexts.appHealthSendDays(vDays),
                    pOk:
                        !vHealth.sendReady ||
                        (vDays != null && vDays < weeklySendLateDays),
                  ),
                  _row(
                    vTexts,
                    pKey: const Key('health-no-file'),
                    pText: vTexts.appHealthNoFile(vHealth.papersWithoutFile),
                    pOk: vHealth.papersWithoutFile == 0,
                  ),
                  _row(
                    vTexts,
                    pKey: const Key('health-retention'),
                    pText: vTexts.appHealthRetention(vHealth.papersPastRetention),
                    pOk: vHealth.papersPastRetention == 0,
                  ),
                  _row(
                    vTexts,
                    pKey: const Key('health-bank'),
                    pText: vTexts.appHealthNoBank(vHealth.statementsWithoutBank),
                    pOk: vHealth.statementsWithoutBank == 0,
                  ),
                  if (!vHealth.needsAttention)
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(vTexts.appHealthAllGood, key: const Key('health-ok')),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
