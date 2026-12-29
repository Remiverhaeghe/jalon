import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/activity_log.dart';
import '../net/pc_link.dart';
import '../storage/pc_bridge_store.dart';
import 'pc_bridge_dialog.dart';

/// Ce que le téléphone a récupéré sur le PC : les fichiers, ou la phrase qui dit pourquoi non.
class PcBoxResult {
  const PcBoxResult({this.files = const [], this.names = const [], this.message});

  final List<Uint8List> files;

  /// Le nom sur le PC de chaque fichier de [files], dans le même ordre.
  final List<String> names;
  final String? message;
}

/// Passe dans l'historique du PC les fichiers de [pResult] dont le rang est dans [pFiled] : ceux
/// qui sont rangés dans l'appli. Un échec n'arrête rien : le fichier reste dans la boîte et sera
/// proposé à la prochaine récupération. Rend le nombre de fichiers passés dans l'historique.
Future<int> archiveOnPc(
  PcBridgeStore pStore,
  PcLink pLink,
  PcBoxResult pResult,
  Set<int> pFiled,
) async {
  final vBridge = await pStore.load();
  var rDone = 0;
  for (final vAt in pFiled) {
    if (vAt < 0 || vAt >= pResult.names.length) {
      continue;
    }
    try {
      await pLink.markDone(vBridge, pResult.names[vAt]);
      rDone++;
    } on PcLinkException {
      // Le motif peut citer l'adresse du PC : il ne va pas au journal
      noteActivity('pont', 'historique du PC impossible', pLevel: LogLevel.warning);
    }
  }

  return rDone;
}

/// Propose les fichiers que le PC garde pour Jalon (dossier `a-envoyer` du récepteur), tous
/// cochés, et rapporte ceux que l'on garde. Rien ne part du téléphone que le jeton, en en-tête.
Future<PcBoxResult> pickFromPc(
  BuildContext pContext,
  PcBridgeStore pStore,
  PcLink pLink, {
  DateTime Function() now = DateTime.now,
}) async {
  final vTexts = AppLocalizations.of(pContext);
  final vBridge = await readyPcBridge(pContext, pStore);
  if (vBridge == null || !pContext.mounted) {
    return const PcBoxResult();
  }
  try {
    final vBox = await pLink.listBox(vBridge);
    if (vBox.isEmpty) {
      noteActivity('pont', 'boîte du PC vide');

      return PcBoxResult(message: vTexts.pcBoxEmpty);
    }
    if (!pContext.mounted) {
      return const PcBoxResult();
    }
    final vChosen = await showDialog<List<PcBoxFile>>(
      context: pContext,
      builder: (_) => _PcBoxDialog(box: vBox),
    );
    if (vChosen == null || vChosen.isEmpty) {
      return const PcBoxResult();
    }
    final vFiles = <Uint8List>[];
    for (final vFile in vChosen) {
      vFiles.add(await pLink.fetch(vBridge, vFile.name));
    }
    final vNames = [for (final vFile in vChosen) vFile.name];
    noteActivity('pont', '${vFiles.length} fichier(s) récupéré(s)');
    await pStore.save(vBridge.withLastFetch(now()));

    return PcBoxResult(files: vFiles, names: vNames);
  } on PcLinkException catch (pError) {
    return PcBoxResult(message: vTexts.pcBoxFailed(pError.reason));
  }
}

class _PcBoxDialog extends StatefulWidget {
  const _PcBoxDialog({required this.box});

  final List<PcBoxFile> box;

  @override
  State<_PcBoxDialog> createState() => _PcBoxDialogState();
}

class _PcBoxDialogState extends State<_PcBoxDialog> {
  late final _on = List<bool>.filled(widget.box.length, true);

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      title: Text(vTexts.pcBoxTitle),
      content: SizedBox(
        width: double.maxFinite,
        child: ListView(
          shrinkWrap: true,
          children: [
            for (var vAt = 0; vAt < widget.box.length; vAt++)
              CheckboxListTile(
                key: Key('pcbox-file-$vAt'),
                value: _on[vAt],
                title: Text(widget.box[vAt].name),
                onChanged: (pValue) => setState(() => _on[vAt] = pValue ?? false),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: const Key('pcbox-cancel'),
          onPressed: () => Navigator.of(pContext).pop(),
          child: Text(vTexts.cancel),
        ),
        FilledButton(
          key: const Key('pcbox-get'),
          onPressed: () => Navigator.of(pContext).pop([
            for (var vAt = 0; vAt < widget.box.length; vAt++)
              if (_on[vAt]) widget.box[vAt],
          ]),
          child: Text(vTexts.pcBoxGet),
        ),
      ],
    );
  }
}
