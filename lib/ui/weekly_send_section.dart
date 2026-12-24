import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/recovery_crypto.dart';
import '../logic/weekly_send.dart';
import '../storage/weekly_send_store.dart';
import 'expandable_text.dart';

/// Réglage de l'envoi automatique de la sauvegarde vers le PC, une fois par semaine.
class WeeklySendSection extends StatefulWidget {
  const WeeklySendSection({super.key, required this.store, this.now = DateTime.now});

  final WeeklySendStore store;

  /// Heure du jour, pour le rond d'état ; remplacée par une heure fixe dans les tests.
  final DateTime Function() now;

  @override
  State<WeeklySendSection> createState() => _WeeklySendSectionState();
}

class _WeeklySendSectionState extends State<WeeklySendSection> {
  WeeklySend _send = const WeeklySend();

  @override
  void initState() {
    super.initState();
    widget.store.load().then((pSend) {
      if (mounted) {
        setState(() => _send = pSend);
      }
    });
  }

  Future<void> _toggle(bool pOn) async {
    if (!pOn) {
      // Éteint : la clé publique est oubliée, une nouvelle clé sera créée à la prochaine activation
      final vOff = WeeklySend(lastSent: _send.lastSent);
      await widget.store.save(vOff);
      if (mounted) {
        setState(() => _send = vOff);
      }

      return;
    }
    final vKeys = await newRecoveryKeys();
    if (!mounted) {
      return;
    }
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (pDialog) => _KeyDialog(recovery: vKeys.recovery),
    );
    final vOn = WeeklySend(enabled: true, publicKey: vKeys.publicKey, lastSent: _send.lastSent);
    await widget.store.save(vOn);
    if (mounted) {
      setState(() => _send = vOn);
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLast = _send.lastSent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        SwitchListTile(
          key: const Key('weekly-send'),
          contentPadding: EdgeInsets.zero,
          title: Text(vTexts.weeklySendTitle),
          subtitle: Text(vTexts.weeklySendHint),
          value: _send.isReady,
          onChanged: _toggle,
        ),
        Row(
          children: [
            if (sendLevelOf(_send, widget.now()) case final SendLevel vLevel) ...[
              Container(
                key: Key('send-light-${vLevel.name}'),
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: switch (vLevel) {
                    SendLevel.fresh => Colors.green,
                    SendLevel.late => Colors.orange,
                    SendLevel.silent => Colors.red,
                  },
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                vLast == null
                    ? vTexts.weeklySendNever
                    : vTexts.weeklySendLast(DateFormat.yMd(vTexts.localeName).format(vLast)),
                key: const Key('weekly-send-last'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Montre la clé de récupération une seule fois.
class _KeyDialog extends StatelessWidget {
  const _KeyDialog({required this.recovery});

  final String recovery;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.weeklyKeyTitle),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExpandableText(vTexts.weeklyKeyBody),
          const SizedBox(height: 12),
          SelectableText(
            recoveryKeyForReading(recovery),
            key: const Key('weekly-key'),
            style: const TextStyle(fontFamily: 'monospace', fontSize: 16),
          ),
        ],
      ),
      actions: [
        TextButton(
          key: const Key('weekly-key-copy'),
          onPressed: () => Clipboard.setData(ClipboardData(text: recovery)),
          child: Text(vTexts.weeklyKeyCopy),
        ),
        FilledButton(
          key: const Key('weekly-key-done'),
          onPressed: () => Navigator.pop(pContext),
          child: Text(vTexts.weeklyKeyDone),
        ),
      ],
    );
  }
}

/// Demande la clé de récupération pour ouvrir une sauvegarde de l'envoi hebdomadaire ; null si on
/// renonce.
Future<String?> askRecoveryKey(BuildContext pContext) {
  final vController = TextEditingController();
  final vTexts = AppLocalizations.of(pContext);

  return showDialog<String>(
    context: pContext,
    builder: (pDialog) => AlertDialog(
      title: Text(vTexts.weeklyKeyAsk),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(vTexts.weeklyKeyAskHint),
          TextField(
            key: const Key('recovery-key-field'),
            controller: vController,
            autofocus: true,
            decoration: InputDecoration(labelText: vTexts.weeklyKeyAsk),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(pDialog), child: Text(vTexts.cancel)),
        FilledButton(
          key: const Key('recovery-key-ok'),
          onPressed: () => Navigator.pop(pDialog, vController.text),
          child: Text(vTexts.backupRestore),
        ),
      ],
    ),
  );
}
