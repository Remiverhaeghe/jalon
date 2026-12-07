import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../state/papers_controller.dart';
import 'folder_screen.dart';

/// Les dossiers de papiers : un par personne, avec ce qui manque et ce qu'il reste à faire.
class PapersScreen extends StatelessWidget {
  const PapersScreen({super.key, required this.papers});

  final PapersController papers;

  Future<void> _newFolder(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vController = TextEditingController();
    final vName = await showDialog<String>(
      context: pContext,
      builder: (pDialog) => AlertDialog(
        title: Text(vTexts.papersNewFolder),
        content: TextField(
          key: const Key('folder-name'),
          controller: vController,
          autofocus: true,
          decoration: InputDecoration(labelText: vTexts.papersFolderName),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(pDialog), child: Text(vTexts.papersCancel)),
          FilledButton(
            key: const Key('folder-save'),
            onPressed: () => Navigator.pop(pDialog, vController.text.trim()),
            child: Text(vTexts.papersSave),
          ),
        ],
      ),
    );
    if (vName != null && vName.isNotEmpty) {
      await papers.addFolder(vName);
    }
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.papersTitle)),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('new-folder'),
        onPressed: () => _newFolder(pContext),
        icon: const Icon(Icons.create_new_folder_outlined),
        label: Text(vTexts.papersNewFolder),
      ),
      body: ListenableBuilder(
        listenable: papers,
        builder: (pBuilder, _) {
          if (papers.folders.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(vTexts.papersEmpty, textAlign: TextAlign.center),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.only(bottom: 96),
            children: [
              for (final vFolder in papers.folders)
                ListTile(
                  key: Key('folder-${vFolder.id}'),
                  leading: const Icon(Icons.folder_outlined),
                  title: Text(vFolder.name),
                  subtitle: Text(
                    vTexts.papersFolderSummary(
                      papers.missingFor(vFolder.id).length,
                      papers.todosFor(vFolder.id).length,
                    ),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => Navigator.of(pContext).push(
                    MaterialPageRoute<void>(
                      builder: (_) => FolderScreen(papers: papers, folderId: vFolder.id),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
