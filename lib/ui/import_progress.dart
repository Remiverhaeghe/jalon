import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';

/// Où en est une lecture de documents : [done] sur [total] ; [total] à 0 tant qu'on ne sait pas.
class ImportProgress extends ValueNotifier<({int done, int total})> {
  ImportProgress() : super((done: 0, total: 0));

  /// Note que [pDone] documents sur [pTotal] sont lus.
  void report(int pDone, int pTotal) => value = (done: pDone, total: pTotal);
}

/// Montre une fenêtre de progression pendant [pWork] : une barre qui avance document par document
/// (ou qui tourne tant que le nombre est inconnu). La fenêtre se ferme seule à la fin, même si la
/// lecture échoue.
Future<T> withImportProgress<T>(
  BuildContext pContext,
  Future<T> Function(ImportProgress pProgress) pWork,
) async {
  final vProgress = ImportProgress();
  final vNavigator = Navigator.of(pContext, rootNavigator: true);
  var vOpen = true;
  showDialog<void>(
    context: pContext,
    barrierDismissible: false,
    useRootNavigator: true,
    builder: (_) => PopScope(canPop: false, child: _ProgressDialog(progress: vProgress)),
  ).whenComplete(() => vOpen = false);
  try {
    return await pWork(vProgress);
  } finally {
    if (vOpen && vNavigator.mounted) {
      vNavigator.pop();
    }
    vProgress.dispose();
  }
}

/// Le rang affiché : au moins 1 et au plus le total.
int _within(int pDone, int pTotal) => pDone < 1 ? 1 : (pDone > pTotal ? pTotal : pDone);

class _ProgressDialog extends StatelessWidget {
  const _ProgressDialog({required this.progress});

  final ImportProgress progress;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return AlertDialog(
      key: const Key('import-progress'),
      title: Text(vTexts.importProgressTitle),
      content: ValueListenableBuilder(
        valueListenable: progress,
        builder: (pBuilder, pValue, _) {
          final vKnown = pValue.total > 0;
          final vShown = _within(pValue.done, pValue.total);

          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              LinearProgressIndicator(
                key: const Key('import-progress-bar'),
                value: vKnown ? pValue.done / pValue.total : null,
              ),
              if (vKnown) ...[
                const SizedBox(height: 12),
                Text(vTexts.importProgressStep(vShown, pValue.total)),
              ],
            ],
          );
        },
      ),
    );
  }
}
