import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../net/pc_link.dart';
import '../storage/pc_bridge_store.dart';

/// Sur l'accueil : « 4 fichiers attendent sur le PC », avec un geste pour les ranger. Rien ne
/// s'affiche sans PC réglé, quand la boîte est vide ou que le PC ne répond pas : la vérification
/// se fait en arrière-plan, une fois à l'ouverture, et ne retarde rien.
class PcWaitingCard extends StatefulWidget {
  const PcWaitingCard({
    super.key,
    required this.pcBridge,
    required this.onFile,
    this.pcLink = const HttpPcLink(),
  });

  final PcBridgeStore pcBridge;
  final PcLink pcLink;

  /// Lance le rangement des fichiers du PC.
  final VoidCallback onFile;

  @override
  State<PcWaitingCard> createState() => _PcWaitingCardState();
}

class _PcWaitingCardState extends State<PcWaitingCard> {
  int _waiting = 0;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    try {
      final vBridge = await widget.pcBridge.load();
      if (!vBridge.isValid) {
        return;
      }
      final vBox = await widget.pcLink.listBox(vBridge);
      if (mounted) {
        setState(() => _waiting = vBox.length);
      }
    } on PcLinkException {
      // Le PC éteint ou hors de portée est normal : pas de carte, pas de message
    }
  }

  @override
  Widget build(BuildContext pContext) {
    if (_waiting == 0) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);

    return Card(
      key: const Key('pc-waiting-card'),
      child: ListTile(
        leading: Badge.count(count: _waiting, child: const Icon(Icons.computer_outlined)),
        title: Text(vTexts.pcWaiting(_waiting)),
        trailing: FilledButton.tonalIcon(
          key: const Key('pc-waiting-file'),
          onPressed: widget.onFile,
          icon: const Icon(Icons.move_to_inbox_outlined),
          label: Text(vTexts.pcWaitingFile),
        ),
      ),
    );
  }
}
