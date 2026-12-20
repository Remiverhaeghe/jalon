import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../storage/file_sharer.dart';
import '../storage/text_clipboard.dart';
import 'termination_text.dart';
import 'expandable_text.dart';

/// Lettre ou mail de résiliation prêt à envoyer. Ce qu'on saisit (nom, adresse, référence) n'est
/// jamais enregistré : le texte se compose à l'écran, se copie ou se partage.
class TerminationScreen extends StatefulWidget {
  const TerminationScreen({
    super.key,
    required this.service,
    required this.today,
    this.effective,
    this.clipboard = const SystemClipboard(),
    this.sharer = const SystemFileSharer(),
  });

  final String service;
  final DateTime today;

  /// Date d'effet proposée au départ (le prochain renouvellement), ou null.
  final DateTime? effective;
  final TextClipboard clipboard;
  final FileSharer sharer;

  @override
  State<TerminationScreen> createState() => _TerminationScreenState();
}

class _TerminationScreenState extends State<TerminationScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _ref = TextEditingController();
  final _city = TextEditingController();
  late DateTime? _effective = widget.effective;
  var _asMail = false;
  String? _message;

  @override
  void dispose() {
    for (final vController in [_name, _address, _ref, _city]) {
      vController.dispose();
    }
    super.dispose();
  }

  TerminationText _text(BuildContext pContext) => buildTermination(
    AppLocalizations.of(pContext),
    pLanguage: Localizations.localeOf(pContext).languageCode,
    pService: widget.service,
    pToday: widget.today,
    pAsMail: _asMail,
    pName: _name.text,
    pAddress: _address.text,
    pRef: _ref.text,
    pCity: _city.text,
    pEffective: _effective,
  );

  Future<void> _pickDate() async {
    final vPicked = await showDatePicker(
      context: context,
      initialDate: _effective ?? widget.today,
      firstDate: widget.today,
      lastDate: DateTime(widget.today.year + 3),
    );
    if (vPicked != null) {
      setState(() => _effective = vPicked);
    }
  }

  Future<void> _copy(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vText = _text(pContext);
    await widget.clipboard.write(_asMail ? '${vText.subject}\n\n${vText.body}' : vText.body);
    if (mounted) {
      setState(() => _message = vTexts.terminationCopied);
    }
  }

  Future<void> _share(BuildContext pContext) async {
    final vText = _text(pContext);
    await widget.sharer.shareText(
      _asMail ? 'resiliation-mail.txt' : 'resiliation-lettre.txt',
      _asMail ? '${vText.subject}\n\n${vText.body}' : vText.body,
      pMime: 'text/plain',
    );
  }

  Widget _field(Key pKey, TextEditingController pController, String pLabel, {int pLines = 1}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: TextField(
          key: pKey,
          controller: pController,
          minLines: pLines,
          maxLines: pLines,
          decoration: InputDecoration(labelText: pLabel),
          onChanged: (_) => setState(() {}),
        ),
      );

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vText = _text(pContext);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.terminationTitle(widget.service))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(vTexts.terminationNote),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              key: const Key('termination-kind'),
              segments: [
                ButtonSegment(value: false, label: Text(vTexts.terminationLetter)),
                ButtonSegment(value: true, label: Text(vTexts.terminationMail)),
              ],
              selected: {_asMail},
              onSelectionChanged: (pValue) => setState(() => _asMail = pValue.first),
            ),
            const SizedBox(height: 12),
            _field(const Key('termination-name'), _name, vTexts.terminationName),
            _field(
              const Key('termination-address'),
              _address,
              vTexts.terminationAddress,
              pLines: 2,
            ),
            _field(const Key('termination-ref'), _ref, vTexts.terminationRef),
            _field(const Key('termination-city'), _city, vTexts.terminationCity),
            OutlinedButton(
              key: const Key('termination-date'),
              onPressed: _pickDate,
              child: Text(
                _effective == null
                    ? vTexts.terminationWhenSoon
                    : vTexts.terminationWhenDate(DateFormat.yMMMMd(vLanguage).format(_effective!)),
              ),
            ),
            if (_effective != null)
              TextButton(
                key: const Key('termination-soon'),
                onPressed: () => setState(() => _effective = null),
                child: Text(vTexts.terminationSoon),
              ),
            const SizedBox(height: 16),
            if (_asMail) Text(vText.subject, style: Theme.of(pContext).textTheme.titleSmall),
            SelectableText(vText.body, key: const Key('termination-body')),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('termination-copy'),
              onPressed: () => _copy(pContext),
              child: Text(vTexts.terminationCopy),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('termination-share'),
              onPressed: () => _share(pContext),
              child: Text(vTexts.terminationShare),
            ),
            const SizedBox(height: 12),
            ExpandableText(vTexts.terminationTip),
            if (_message != null) ...[
              const SizedBox(height: 8),
              Semantics(liveRegion: true, child: Text(_message!)),
            ],
          ],
        ),
      ),
    );
  }
}
