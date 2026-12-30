import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/papers.dart';
import '../logic/retention.dart';
import '../state/papers_controller.dart';
import 'paper_text.dart';

/// Les papiers dont le délai de conservation est passé, avec de quoi les retirer d'un coup. Reste
/// invisible tant qu'il n'y en a aucun.
class RetentionSection extends StatelessWidget {
  const RetentionSection({super.key, required this.papers, required this.folderIds});

  final PapersController papers;

  /// Dossiers montrés : seuls leurs papiers sont comptés.
  final Set<String> folderIds;

  List<Paper> _expired() => pastRetention([
    for (final vPaper in papers.data.papers)
      if (folderIds.contains(vPaper.folderId)) vPaper,
  ], papers.now);

  Future<void> _open(BuildContext pContext, List<Paper> pExpired) async {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).toString();
    final vChoice = await showDialog<String>(
      context: pContext,
      builder: (pDialog) => AlertDialog(
        title: Text(vTexts.retentionTitle(pExpired.length)),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView(
            shrinkWrap: true,
            children: [
              Text(vTexts.retentionHint),
              const SizedBox(height: 8),
              for (final vPaper in pExpired)
                ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    '${paperKindLabel(vTexts, vPaper.kind)} '
                    '${periodText(vLocale, vPaper.period, vPaper.kind.cadence)}',
                  ),
                  subtitle: Text(papers.folderById(vPaper.folderId)?.name ?? ''),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            key: const Key('retention-close'),
            onPressed: () => Navigator.pop(pDialog, 'keep'),
            child: Text(vTexts.retentionKeep),
          ),
          TextButton(
            key: const Key('retention-archive'),
            onPressed: () => Navigator.pop(pDialog, 'archive'),
            child: Text(vTexts.retentionArchive(pExpired.length)),
          ),
          FilledButton(
            key: const Key('retention-remove'),
            onPressed: () => Navigator.pop(pDialog, 'remove'),
            child: Text(vTexts.retentionRemove(pExpired.length)),
          ),
        ],
      ),
    );
    for (final vPaper in vChoice == null || vChoice == 'keep' ? <Paper>[] : pExpired) {
      if (vChoice == 'archive') {
        await papers.setPaperArchived(vPaper.id, pArchived: true);
      } else {
        await papers.removePaper(vPaper.id);
      }
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vExpired = _expired();
    if (vExpired.isEmpty) {
      return const SizedBox.shrink();
    }
    final vTexts = AppLocalizations.of(pContext);

    return ListTile(
      key: const Key('retention-open'),
      leading: const Icon(Icons.auto_delete_outlined),
      title: Text(vTexts.retentionTitle(vExpired.length)),
      subtitle: Text(vTexts.retentionSubtitle),
      onTap: () => _open(pContext, vExpired),
    );
  }
}
