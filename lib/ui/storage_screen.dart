import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/paper_tree.dart';
import '../logic/storage_usage.dart';
import '../state/papers_controller.dart';
import '../state/storage_entries.dart';
import 'duplicates_tile.dart';
import 'paper_category_text.dart';
import 'paper_text.dart';

Color storageColor(StorageLevel pLevel) => switch (pLevel) {
  StorageLevel.good => Colors.green.shade400,
  StorageLevel.warn => Colors.amber.shade600,
  StorageLevel.bad => Colors.red.shade400,
};

/// Espace pris par les papiers : un voyant et le total, la part de chaque type et les plus gros
/// fichiers, avec ce qu'on peut ranger.
class StorageScreen extends StatelessWidget {
  const StorageScreen({super.key, required this.papers});

  final PapersController papers;

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.storageTitle)),
      body: FutureBuilder<List<StorageEntry>>(
        future: loadStorageEntries(papers),
        builder: (pBuilder, pSnapshot) {
          final vEntries = pSnapshot.data;
          if (vEntries == null) {
            return const Center(child: CircularProgressIndicator());
          }
          final vReport = storageReport(vEntries, papers.now);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  Icon(Icons.circle, color: storageColor(vReport.level), size: 20),
                  const SizedBox(width: 12),
                  Text(
                    key: const Key('storage-total'),
                    formatBytes(vReport.totalBytes, pLanguage: vLanguage),
                    style: Theme.of(pContext).textTheme.headlineMedium,
                  ),
                ],
              ),
              if (vReport.pastRetention > 0)
                ListTile(
                  key: const Key('storage-old'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.inventory_2_outlined),
                  title: Text(vTexts.storageOld(vReport.pastRetention)),
                  trailing: Text(formatBytes(vReport.pastRetentionBytes, pLanguage: vLanguage)),
                ),
              DuplicatesTile(papers: papers),
              const SizedBox(height: 8),
              for (final (vKind, vBytes) in vReport.byKind)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(paperCategoryIcon(paperCategory(vKind))),
                  title: Text(paperKindLabel(vTexts, vKind)),
                  subtitle: LinearProgressIndicator(
                    value: vReport.totalBytes == 0 ? 0 : vBytes / vReport.totalBytes,
                  ),
                  trailing: Text(formatBytes(vBytes, pLanguage: vLanguage)),
                ),
              if (vReport.biggest.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(vTexts.storageBiggest, style: Theme.of(pContext).textTheme.titleSmall),
                for (final vEntry in vReport.biggest)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.description_outlined),
                    title: Text(paperKindLabel(vTexts, vEntry.paper.kind)),
                    subtitle: Text('${vEntry.paper.period.month}/${vEntry.paper.period.year}'),
                    trailing: Text(formatBytes(vEntry.bytes, pLanguage: vLanguage)),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }
}
