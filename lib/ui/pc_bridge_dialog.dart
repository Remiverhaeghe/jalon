import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/pc_bridge.dart';
import '../storage/pc_bridge_store.dart';
import 'expandable_text.dart';

/// Réglage du pont vers l'ordinateur : adresse, port et jeton affichés par le récepteur. Rend le
/// nouveau réglage, ou null si on annule.
Future<PcBridge?> askPcBridge(BuildContext pContext, PcBridge pCurrent) => showDialog<PcBridge>(
  context: pContext,
  builder: (_) => _PcBridgeDialog(current: pCurrent),
);

/// Pont prêt à servir : celui du réglage, ou celui que l'on saisit à l'instant. Null si le réglage
/// est refusé ou si l'écran a disparu entre-temps.
Future<PcBridge?> readyPcBridge(BuildContext pContext, PcBridgeStore pStore) async {
  final vBridge = await pStore.load();
  if (vBridge.isValid) {
    return vBridge;
  }
  if (!pContext.mounted) {
    return null;
  }
  final vNew = await askPcBridge(pContext, vBridge);
  if (vNew == null) {
    return null;
  }
  await pStore.save(vNew);

  return vNew;
}

class _PcBridgeDialog extends StatefulWidget {
  const _PcBridgeDialog({required this.current});

  final PcBridge current;

  @override
  State<_PcBridgeDialog> createState() => _PcBridgeDialogState();
}

class _PcBridgeDialogState extends State<_PcBridgeDialog> {
  late final _host = TextEditingController(text: widget.current.host);
  late final _port = TextEditingController(text: '${widget.current.port}');
  late final _token = TextEditingController(text: widget.current.token);

  PcBridge get _value => PcBridge(
    host: _host.text.trim(),
    port: int.tryParse(_port.text.trim()) ?? 0,
    token: _token.text.trim(),
  );

  @override
  void dispose() {
    _host.dispose();
    _port.dispose();
    _token.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    // Le dialogue se reconstruit à chaque frappe : le bouton suit la validité du réglage
    return ListenableBuilder(
      listenable: Listenable.merge([_host, _port, _token]),
      builder: (pContext, _) => AlertDialog(
        title: Text(vTexts.pcBridgeTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExpandableText(vTexts.pcBridgeHint),
              const SizedBox(height: 12),
              TextField(
                key: const Key('pc-host'),
                controller: _host,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: vTexts.pcBridgeHost),
              ),
              TextField(
                key: const Key('pc-port'),
                controller: _port,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: vTexts.pcBridgePort),
              ),
              TextField(
                key: const Key('pc-token'),
                controller: _token,
                obscureText: true,
                decoration: InputDecoration(labelText: vTexts.pcBridgeToken),
              ),
              if (!_value.isValid && _host.text.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: ExpandableText(vTexts.pcBridgeInvalid, key: const Key('pc-invalid')),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(pContext), child: Text(vTexts.cancel)),
          FilledButton(
            key: const Key('pc-save'),
            onPressed: _value.isValid ? () => Navigator.pop(pContext, _value) : null,
            child: Text(vTexts.pcBridgeSave),
          ),
        ],
      ),
    );
  }
}
