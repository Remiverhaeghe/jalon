import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/people.dart';
import '../logic/savs_form.dart';
import '../logic/savs_pdf.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import 'people_screen.dart';
import 'expandable_text.dart';

/// Dossier de demande SAVS/SAMSAH : on le remplit rubrique par rubrique, les fiches des proches
/// préremplissent l'identité, et le PDF à champs remplissables se partage. Les réponses restent
/// dans les réglages du téléphone, derrière le code de l'appli.
class SavsScreen extends StatelessWidget {
  const SavsScreen({
    super.key,
    required this.settings,
    this.sharer = const SystemFileSharer(),
    this.spec,
  });

  final SettingsController settings;

  /// Formulaire à remplir ; le dossier SAVS/SAMSAH par défaut.
  final FormSpec? spec;

  FormSpec get _spec => spec ?? savsSpec;
  final FileSharer sharer;

  Future<void> _share(BuildContext pContext) async {
    final vBytes = await buildSavsPdf(settings.formAnswers(_spec.id), pSpec: _spec);
    await sharer.shareBytes(_spec.fileName, vBytes, pMime: 'application/pdf');
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(_spec.title)),
      body: ListenableBuilder(
        listenable: settings,
        builder: (pBuilder, _) {
          final vAnswers = settings.formAnswers(_spec.id);
          final vProgress = savsProgress(vAnswers, pSections: _spec.sections);

          return ListView(
            padding: const EdgeInsets.all(8),
            children: [
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(vTexts.savsProgress(vProgress.done, vProgress.total)),
              ),
              FilledButton.icon(
                key: const Key('savs-pdf'),
                onPressed: () => _share(pContext),
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: Text(vTexts.savsShare),
              ),
              for (final vSection in _spec.sections)
                ListTile(
                  key: Key('savs-section-${vSection.id}'),
                  title: Text(vSection.title),
                  subtitle: Text(
                    vTexts.savsSectionProgress(
                      [
                        for (final vField in vSection.fields)
                          if ((vAnswers[vField.id] ?? '').trim().isNotEmpty) vField,
                      ].length,
                      vSection.fields.length,
                    ),
                  ),
                  leading: const Icon(Icons.edit_note_outlined),
                  onTap: () => Navigator.of(pContext).push(
                    MaterialPageRoute<void>(
                      builder: (_) => SavsSectionScreen(
                        settings: settings,
                        section: vSection,
                        formId: _spec.id,
                      ),
                    ),
                  ),
                ),
              Padding(padding: const EdgeInsets.all(8), child: ExpandableText(vTexts.savsHint)),
            ],
          );
        },
      ),
    );
  }
}

/// Une rubrique du dossier : champs de texte, choix et, pour une personne, le remplissage depuis
/// une fiche.
class SavsSectionScreen extends StatefulWidget {
  const SavsSectionScreen({
    super.key,
    required this.settings,
    required this.section,
    this.formId = 'savs',
  });

  final SettingsController settings;
  final SavsSection section;
  final String formId;

  @override
  State<SavsSectionScreen> createState() => _SavsSectionScreenState();
}

class _SavsSectionScreenState extends State<SavsSectionScreen> {
  late final Map<String, String> _answers = {
    for (final vField in widget.section.fields)
      vField.id: widget.settings.formAnswers(widget.formId)[vField.id] ?? '',
  };
  final _controllers = <String, TextEditingController>{};

  TextEditingController _controller(SavsField pField) =>
      _controllers.putIfAbsent(pField.id, () => TextEditingController(text: _answers[pField.id]));

  @override
  void dispose() {
    for (final vController in _controllers.values) {
      vController.dispose();
    }
    super.dispose();
  }

  Future<void> _save() => widget.settings.setFormAnswers(widget.formId, _answers);

  Future<void> _fill() async {
    final vTexts = AppLocalizations.of(context);
    final vPeople = sortedPeople(widget.settings.people);
    final vPerson = await showDialog<Person>(
      context: context,
      builder: (pContext) => SimpleDialog(
        title: Text(vTexts.savsFillFrom),
        children: [
          if (vPeople.isEmpty)
            Padding(padding: const EdgeInsets.all(16), child: Text(vTexts.savsNoPeople)),
          for (final vOne in vPeople)
            SimpleDialogOption(
              key: Key('savs-fill-${vOne.id}'),
              onPressed: () => Navigator.of(pContext).pop(vOne),
              child: Text('${vOne.displayName} (${personRoleLabel(vTexts, vOne.role)})'),
            ),
        ],
      ),
    );
    if (vPerson == null) {
      return;
    }
    final vFilled = fillFromPerson(widget.section, vPerson);
    setState(() {
      _answers.addAll(vFilled);
      for (final vEntry in vFilled.entries) {
        _controllers[vEntry.key]?.text = vEntry.value;
      }
    });
  }

  Widget _input(SavsField pField) {
    switch (pField.kind) {
      case SavsKind.text:
      case SavsKind.multiline:
      case SavsKind.date:
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: TextField(
            key: Key('savs-${pField.id}'),
            controller: _controller(pField),
            maxLines: pField.kind == SavsKind.multiline ? 4 : 1,
            minLines: pField.kind == SavsKind.multiline ? 2 : 1,
            keyboardType: pField.kind == SavsKind.date ? TextInputType.datetime : null,
            decoration: InputDecoration(labelText: pField.label),
            onChanged: (pValue) => _answers[pField.id] = pValue,
          ),
        );
      case SavsKind.choice:
        return _chips(pField, multi: false);
      case SavsKind.multi:
        return _chips(pField, multi: true);
    }
  }

  Widget _chips(SavsField pField, {required bool multi}) {
    final vChosen = multi ? selectedOptions(_answers[pField.id]) : {_answers[pField.id] ?? ''};

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(pField.label),
          Wrap(
            spacing: 8,
            children: [
              for (final vOption in pField.options)
                FilterChip(
                  key: Key('savs-${pField.id}-$vOption'),
                  label: Text(vOption),
                  selected: vChosen.contains(vOption),
                  onSelected: (pOn) => setState(() {
                    if (multi) {
                      final vNext = {...vChosen};
                      pOn ? vNext.add(vOption) : vNext.remove(vOption);
                      _answers[pField.id] = vNext.join(multiSeparator);
                    } else {
                      _answers[pField.id] = pOn ? vOption : '';
                    }
                  }),
                ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);

    return PopScope(
      onPopInvokedWithResult: (pDidPop, _) {
        if (pDidPop) {
          _save();
        }
      },
      child: Scaffold(
        appBar: AppBar(title: Text(widget.section.title)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (widget.section.fromPerson)
              Align(
                alignment: Alignment.centerLeft,
                child: OutlinedButton.icon(
                  key: const Key('savs-fill'),
                  onPressed: _fill,
                  icon: const Icon(Icons.person_search_outlined),
                  label: Text(vTexts.savsFillFrom),
                ),
              ),
            for (final vField in widget.section.fields) _input(vField),
          ],
        ),
      ),
    );
  }
}
