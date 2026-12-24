import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../state/papers_controller.dart';

/// Journal d'une démarche : ce qui s'est dit, quand, avec qui.
class JournalSheet extends StatefulWidget {
  const JournalSheet({super.key, required this.papers, required this.todoId});

  final PapersController papers;
  final String todoId;

  @override
  State<JournalSheet> createState() => _JournalSheetState();
}

class _JournalSheetState extends State<JournalSheet> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    await widget.papers.addTodoNote(widget.todoId, _controller.text);
    _controller.clear();
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLocale = Localizations.localeOf(pContext).languageCode;

    return ListenableBuilder(
      listenable: widget.papers,
      builder: (pBuilder, _) {
        final vNotes = [
          for (final vTodo in widget.papers.data.todos)
            if (vTodo.id == widget.todoId) ...vTodo.notes,
        ];

        return Padding(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + MediaQuery.viewInsetsOf(pContext).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(vTexts.todoJournal, style: Theme.of(pContext).textTheme.titleMedium),
              if (vNotes.isEmpty) Text(vTexts.todoJournalEmpty),
              for (final vNote in vNotes.reversed)
                ListTile(
                  dense: true,
                  title: Text(vNote.text),
                  subtitle: Text(DateFormat.yMMMMd(vLocale).format(vNote.on)),
                ),
              TextField(
                key: const Key('journal-text'),
                controller: _controller,
                decoration: InputDecoration(
                  labelText: vTexts.todoJournalHint,
                  suffixIcon: IconButton(
                    key: const Key('journal-add'),
                    tooltip: vTexts.todoJournalAdd,
                    icon: const Icon(Icons.add),
                    onPressed: _add,
                  ),
                ),
                onSubmitted: (_) => _add(),
              ),
            ],
          ),
        );
      },
    );
  }
}
