import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/weekly_send.dart';
import '../storage/weekly_send_store.dart';

/// Bandeau de l'accueil quand la sauvegarde hebdomadaire n'est pas partie depuis trois semaines :
/// le téléphone n'a pas rejoint le Wi-Fi de la maison, ou le PC est éteint.
class WeeklySendLateBanner extends StatefulWidget {
  const WeeklySendLateBanner({super.key, required this.store, required this.now});

  final WeeklySendStore store;
  final DateTime Function() now;

  @override
  State<WeeklySendLateBanner> createState() => _WeeklySendLateBannerState();
}

class _WeeklySendLateBannerState extends State<WeeklySendLateBanner> {
  int? _late;

  @override
  void initState() {
    super.initState();
    widget.store.load().then((pSend) {
      final vLate = weeklySendLateBy(pSend, widget.now());
      if (mounted && vLate != null) {
        setState(() => _late = vLate);
      }
    });
  }

  @override
  Widget build(BuildContext pContext) {
    final vLate = _late;
    if (vLate == null) {
      return const SizedBox.shrink();
    }
    final vScheme = Theme.of(pContext).colorScheme;

    return Card(
      key: const Key('weekly-late'),
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      color: vScheme.errorContainer,
      child: ListTile(
        leading: Icon(Icons.cloud_off_outlined, color: vScheme.onErrorContainer),
        title: Text(
          AppLocalizations.of(pContext).weeklyLate(vLate),
          style: TextStyle(color: vScheme.onErrorContainer),
        ),
      ),
    );
  }
}
