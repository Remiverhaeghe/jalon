import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/duplicate_papers.dart';
import '../logic/storage_usage.dart';
import '../state/paper_dedupe.dart';
import '../state/papers_controller.dart';

/// Cherche les fichiers en double (le même scan importé deux fois) et les fusionne d'un toucher :
/// les papiers restent, ils partagent un seul fichier.
class DuplicatesTile extends StatefulWidget {
  const DuplicatesTile({super.key, required this.papers, this.onMerged});

  final PapersController papers;
  final VoidCallback? onMerged;

  @override
  State<DuplicatesTile> createState() => _DuplicatesTileState();
}

class _DuplicatesTileState extends State<DuplicatesTile> {
  List<DuplicateGroup>? _groups;
  bool _busy = false;

  Future<void> _search() async {
    setState(() => _busy = true);
    final vGroups = duplicateGroups(await digestedPapers(widget.papers));
    if (mounted) {
      setState(() {
        _groups = vGroups;
        _busy = false;
      });
    }
  }

  Future<void> _merge(List<DuplicateGroup> pGroups) async {
    final vTexts = AppLocalizations.of(context);
    final vLanguage = Localizations.localeOf(context).languageCode;
    final vMessenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    final vSaved = await mergeDuplicates(widget.papers, pGroups);
    vMessenger.showSnackBar(
      SnackBar(content: Text(vTexts.duplicatesMerged(formatBytes(vSaved, pLanguage: vLanguage)))),
    );
    widget.onMerged?.call();
    if (mounted) {
      setState(() {
        _groups = const [];
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vGroups = _groups;
    if (_busy) {
      return const ListTile(
        key: Key('duplicates-busy'),
        contentPadding: EdgeInsets.zero,
        leading: SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2)),
      );
    }
    if (vGroups == null) {
      return ListTile(
        key: const Key('duplicates-search'),
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.content_copy_outlined),
        title: Text(vTexts.duplicatesSearch),
        onTap: _search,
      );
    }
    if (vGroups.isEmpty) {
      return ListTile(
        key: const Key('duplicates-none'),
        contentPadding: EdgeInsets.zero,
        leading: const Icon(Icons.check_circle_outline),
        title: Text(vTexts.duplicatesNone),
      );
    }
    final vFiles = vGroups.fold<int>(0, (pSum, pGroup) => pSum + pGroup.extras.length);
    final vBytes = vGroups.fold<int>(0, (pSum, pGroup) => pSum + pGroup.savedBytes);

    return ListTile(
      key: const Key('duplicates-merge'),
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.merge_type),
      title: Text(vTexts.duplicatesFound(vFiles)),
      trailing: Text(formatBytes(vBytes, pLanguage: vLanguage)),
      onTap: () => _merge(vGroups),
    );
  }
}
