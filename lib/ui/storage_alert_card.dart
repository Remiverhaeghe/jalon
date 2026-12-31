import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/storage_usage.dart';
import '../state/papers_controller.dart';
import '../state/storage_entries.dart';
import 'storage_screen.dart';

/// Carte d'accueil qui n'apparaît que lorsque les papiers pèsent lourd (1 Go ou plus) : le voyant,
/// la taille, et un toucher ouvre l'écran de l'espace utilisé.
class StorageAlertCard extends StatefulWidget {
  const StorageAlertCard({super.key, required this.papers});

  final PapersController papers;

  @override
  State<StorageAlertCard> createState() => _StorageAlertCardState();
}

class _StorageAlertCardState extends State<StorageAlertCard> {
  late final Future<List<StorageEntry>> _entries = loadStorageEntries(widget.papers);

  @override
  Widget build(BuildContext pContext) => FutureBuilder<List<StorageEntry>>(
    future: _entries,
    builder: (pBuilder, pSnapshot) {
      final vEntries = pSnapshot.data;
      if (vEntries == null) {
        return const SizedBox.shrink();
      }
      final vReport = storageReport(vEntries, widget.papers.now);
      if (vReport.level == StorageLevel.good) {
        return const SizedBox.shrink();
      }
      final vTexts = AppLocalizations.of(pContext);
      final vLanguage = Localizations.localeOf(pContext).languageCode;

      return Card(
        key: const Key('storage-alert'),
        child: ListTile(
          leading: Icon(Icons.sd_storage_outlined, color: storageColor(vReport.level)),
          title: Text(vTexts.storageAlert(formatBytes(vReport.totalBytes, pLanguage: vLanguage))),
          onTap: () => Navigator.of(pContext).push(
            MaterialPageRoute<void>(builder: (_) => StorageScreen(papers: widget.papers)),
          ),
        ),
      );
    },
  );
}
