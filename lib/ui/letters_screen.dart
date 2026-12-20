import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../storage/file_sharer.dart';
import '../storage/text_clipboard.dart';
import 'letter_text.dart';
import 'termination_text.dart';
import 'expandable_text.dart';

/// Courriers types : contester un prélèvement, demander le remboursement de frais, annoncer un
/// changement d'adresse. Rien de ce qu'on saisit n'est enregistré : le texte se compose à l'écran,
/// se copie ou se partage.
class LettersScreen extends StatefulWidget {
  const LettersScreen({
    super.key,
    required this.today,
    this.clipboard = const SystemClipboard(),
    this.sharer = const SystemFileSharer(),
    this.initialKind = LetterKind.dispute,
    this.initialDetail = '',
    this.initialDate,
  });

  final DateTime today;
  final TextClipboard clipboard;
  final FileSharer sharer;

  /// Courrier ouvert d'avance, par exemple une relance depuis une démarche envoyée.
  final LetterKind initialKind;
  final String initialDetail;
  final DateTime? initialDate;

  @override
  State<LettersScreen> createState() => _LettersScreenState();
}

class _LettersScreenState extends State<LettersScreen> {
  final _name = TextEditingController();
  final _address = TextEditingController();
  final _ref = TextEditingController();
  final _city = TextEditingController();
  late final _detail = TextEditingController(text: widget.initialDetail);
  late var _kind = widget.initialKind;
  var _asMail = false;
  late DateTime? _date = widget.initialDate;
  String? _message;

  @override
  void dispose() {
    for (final vController in [_name, _address, _ref, _city, _detail]) {
      vController.dispose();
    }
    super.dispose();
  }

  String _kindName(AppLocalizations pTexts, LetterKind pKind) => switch (pKind) {
    LetterKind.dispute => pTexts.lettersKindDispute,
    LetterKind.fees => pTexts.lettersKindFees,
    LetterKind.address => pTexts.lettersKindAddress,
    LetterKind.followUp => pTexts.lettersKindFollowUp,
  };

  String _detailLabel(AppLocalizations pTexts) => switch (_kind) {
    LetterKind.dispute => pTexts.lettersDetailDispute,
    LetterKind.fees => pTexts.lettersDetailFees,
    LetterKind.address => pTexts.lettersDetailAddress,
    LetterKind.followUp => pTexts.lettersDetailFollowUp,
  };

  TerminationText _text(BuildContext pContext) => buildLetter(
    AppLocalizations.of(pContext),
    pKind: _kind,
    pLanguage: Localizations.localeOf(pContext).languageCode,
    pToday: widget.today,
    pAsMail: _asMail,
    pDetail: _detail.text,
    pName: _name.text,
    pAddress: _address.text,
    pRef: _ref.text,
    pCity: _city.text,
    pDate: _date,
  );

  Future<void> _pickDate() async {
    final vPicked = await showDatePicker(
      context: context,
      initialDate: _date ?? widget.today,
      firstDate: DateTime(widget.today.year - 3),
      lastDate: DateTime(widget.today.year + 3),
    );
    if (vPicked != null) {
      setState(() => _date = vPicked);
    }
  }

  String _full(TerminationText pText) => '${pText.subject}\n\n${pText.body}';

  Future<void> _copy(BuildContext pContext) async {
    final vTexts = AppLocalizations.of(pContext);
    final vText = _text(pContext);
    await widget.clipboard.write(_asMail ? _full(vText) : vText.body);
    if (mounted) {
      setState(() => _message = vTexts.terminationCopied);
    }
  }

  Future<void> _share(BuildContext pContext) async {
    final vText = _text(pContext);
    await widget.sharer.shareText(
      _asMail ? 'courrier-mail.txt' : 'courrier-lettre.txt',
      _asMail ? _full(vText) : vText.body,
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
      appBar: AppBar(title: Text(vTexts.lettersTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(vTexts.terminationNote),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [
                for (final vKind in LetterKind.values)
                  ChoiceChip(
                    key: Key('letter-kind-${vKind.name}'),
                    label: Text(_kindName(vTexts, vKind)),
                    selected: _kind == vKind,
                    onSelected: (_) => setState(() => _kind = vKind),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            SegmentedButton<bool>(
              key: const Key('letter-format'),
              segments: [
                ButtonSegment(value: false, label: Text(vTexts.terminationLetter)),
                ButtonSegment(value: true, label: Text(vTexts.terminationMail)),
              ],
              selected: {_asMail},
              onSelectionChanged: (pValue) => setState(() => _asMail = pValue.first),
            ),
            const SizedBox(height: 12),
            _field(const Key('letter-detail'), _detail, _detailLabel(vTexts), pLines: 2),
            _field(const Key('letter-name'), _name, vTexts.terminationName),
            _field(const Key('letter-address'), _address, vTexts.terminationAddress, pLines: 2),
            _field(const Key('letter-ref'), _ref, vTexts.terminationRef),
            _field(const Key('letter-city'), _city, vTexts.terminationCity),
            Row(
              children: [
                OutlinedButton(
                  key: const Key('letter-date'),
                  onPressed: _pickDate,
                  child: Text(
                    _date == null
                        ? vTexts.lettersDate
                        : DateFormat.yMMMMd(vLanguage).format(_date!),
                  ),
                ),
                if (_date != null)
                  TextButton(
                    key: const Key('letter-no-date'),
                    onPressed: () => setState(() => _date = null),
                    child: Text(vTexts.lettersNoDate),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (_asMail) Text(vText.subject, style: Theme.of(pContext).textTheme.titleSmall),
            SelectableText(vText.body, key: const Key('letter-body')),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('letter-copy'),
              onPressed: () => _copy(pContext),
              child: Text(vTexts.terminationCopy),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              key: const Key('letter-share'),
              onPressed: () => _share(pContext),
              child: Text(vTexts.terminationShare),
            ),
            const SizedBox(height: 12),
            if (_kind == LetterKind.dispute) ExpandableText(vTexts.lettersTipDispute),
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
