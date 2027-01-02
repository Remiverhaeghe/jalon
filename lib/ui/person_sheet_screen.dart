import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/paper_contact.dart';
import '../logic/papers.dart';
import '../logic/people.dart';
import '../state/papers_controller.dart';
import '../state/settings_controller.dart';
import '../storage/text_clipboard.dart';
import 'folder_card.dart';
import 'folder_screen.dart';
import 'people_screen.dart';

/// La fiche d'une personne sur une page : qui elle est, ses coordonnées (un geste les recopie),
/// ses papiers et les démarches qui l'attendent. Tout vient des fiches et des dossiers du
/// téléphone, rien n'est envoyé.
class PersonSheetScreen extends StatelessWidget {
  const PersonSheetScreen({
    super.key,
    required this.person,
    required this.settings,
    this.papers,
    this.clipboard = const SystemClipboard(),
  });

  final Person person;
  final SettingsController settings;
  final PapersController? papers;
  final TextClipboard clipboard;

  Future<void> _copy(BuildContext pContext, String pValue) async {
    final vMessenger = ScaffoldMessenger.of(pContext);
    final vText = AppLocalizations.of(pContext).peopleCopied;
    await clipboard.write(pValue);
    vMessenger.showSnackBar(SnackBar(content: Text(vText)));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vPapers = papers;
    final vFolder = vPapers == null ? null : folderOfPerson(vPapers.folders, person);
    final vName = person.displayName.isEmpty ? '—' : person.displayName;
    final vLines = <(String, IconData, String)>[
      if (person.mobile.isNotEmpty) ('mobile', Icons.smartphone_outlined, person.mobile),
      if (person.phone.isNotEmpty) ('phone', Icons.call_outlined, person.phone),
      if (person.email.isNotEmpty) ('email', Icons.mail_outline, person.email),
      if (person.address.isNotEmpty) ('address', Icons.home_outlined, person.address),
      if (person.birthDate != null)
        (
          'birth',
          Icons.cake_outlined,
          [
            formatFrenchDate(person.birthDate!),
            if (person.birthPlace.isNotEmpty) person.birthPlace,
          ].join(' · '),
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(vName)),
      body: ListenableBuilder(
        listenable: Listenable.merge([settings, ?vPapers]),
        builder: (pBuilder, _) {
          final List<PaperTodo> vTodos = vFolder == null ? const [] : vPapers!.todosFor(vFolder.id);
          final vPaperCount = vFolder == null ? 0 : vPapers!.papersFor(vFolder.id).length;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: [
              FolderCard(
                key: const Key('person-sheet-head'),
                name: vName,
                onTap: () {},
                subtitle: Text(personRoleLabel(vTexts, person.role)),
                trailing: Badge(
                  key: const Key('person-sheet-missing'),
                  isLabelVisible: person.missingCount > 0,
                  label: Text('${person.missingCount}'),
                  backgroundColor: Colors.orange.shade800,
                  child: Icon(
                    person.missingCount == 0 ? Icons.check_circle_outline : Icons.person_outline,
                  ),
                ),
              ),
              if (vLines.isEmpty)
                ListTile(
                  key: const Key('person-sheet-no-contact'),
                  leading: const Icon(Icons.contact_page_outlined),
                  title: Text(vTexts.personSheetNoContact),
                ),
              for (final (vId, vIcon, vValue) in vLines)
                ListTile(
                  key: Key('person-sheet-$vId'),
                  leading: Icon(vIcon),
                  title: Text(vValue),
                  trailing: const Icon(Icons.copy, size: 18),
                  onTap: () => _copy(pContext, vValue),
                ),
              const Divider(),
              ListTile(
                key: const Key('person-sheet-papers'),
                leading: const Icon(Icons.folder_open_outlined),
                title: Text(vTexts.personSheetPapers(vPaperCount)),
                enabled: vFolder != null,
                onTap: vFolder == null
                    ? null
                    : () => Navigator.of(pContext).push(
                        MaterialPageRoute<void>(
                          builder: (_) => FolderScreen(
                            papers: vPapers!,
                            folderId: vFolder.id,
                            settings: settings,
                          ),
                        ),
                      ),
              ),
              ListTile(
                key: const Key('person-sheet-todos-head'),
                leading: const Icon(Icons.event_note_outlined),
                title: Text(vTexts.personSheetTodos(vTodos.length)),
              ),
              for (final vTodo in vTodos)
                ListTile(
                  key: Key('person-sheet-todo-${vTodo.id}'),
                  contentPadding: const EdgeInsets.only(left: 56, right: 16),
                  title: Text(vTodo.title),
                  subtitle: vTodo.due == null ? null : Text(formatFrenchDate(vTodo.due!)),
                ),
            ],
          );
        },
      ),
    );
  }
}
