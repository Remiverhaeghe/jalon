import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/statement.dart';
import '../logic/statement_item.dart';
import '../logic/statement_pdf.dart';
import '../logic/statement_recurring.dart';
import '../logic/statement_review.dart';
import '../state/items_controller.dart';
import '../state/settings_controller.dart';
import '../storage/file_sharer.dart';
import '../storage/pdf_text.dart';
import 'statements_sections.dart';

/// Analyse de relevés de compte (export CSV ou PDF) : dépenses par famille, budgets, paiements
/// qui reviennent, doublons, tendances. Rien n'est enregistré sauf les choix de famille et les
/// budgets (dans les réglages) ; rien ne part du téléphone.
class StatementsScreen extends StatefulWidget {
  const StatementsScreen({
    super.key,
    required this.items,
    this.settings,
    this.pickFile = pickBytesFile,
    this.pdfReader = readPdfText,
  });

  final ItemsController items;

  /// Réglages où se rangent les choix de famille et les budgets ; sans eux, l'écran les ignore.
  final SettingsController? settings;

  /// Choix du fichier ; remplacé par un faux dans les tests.
  final BytesFilePicker pickFile;

  /// Extraction du texte d'un PDF ; remplacée par un faux dans les tests.
  final PdfTextReader pdfReader;

  @override
  State<StatementsScreen> createState() => _StatementsScreenState();
}

class _StatementsScreenState extends State<StatementsScreen> {
  final _sources = <List<StatementLine>>[];
  var _skipped = 0;
  var _checked = 0;
  var _failed = 0;
  String? _message;
  final _added = <String>{};

  bool _isPdf(Uint8List pBytes) =>
      pBytes.length > 4 &&
      pBytes[0] == 0x25 &&
      pBytes[1] == 0x50 &&
      pBytes[2] == 0x44 &&
      pBytes[3] == 0x46;

  Future<void> _choose(AppLocalizations pTexts, {required bool pAppend}) async {
    final vBytes = await widget.pickFile();
    if (vBytes == null) {
      return;
    }
    final String vText;
    if (_isPdf(vBytes)) {
      try {
        vText = widget.pdfReader(vBytes);
      } on Object {
        setState(() => _message = pTexts.statementsPdfFailed);

        return;
      }
    } else {
      vText = utf8.decode(vBytes, allowMalformed: true);
    }
    final vLayout = vText.contains('Débit EUROS');
    final vImport = vLayout ? parseLayoutStatement(vText) : parseStatementCsv(vText);
    final vCheck = vLayout ? checkLayoutBalances(vText) : null;
    setState(() {
      if (!pAppend) {
        _sources.clear();
        _skipped = 0;
        _checked = 0;
        _failed = 0;
        _added.clear();
      }
      if (vImport.lines.isEmpty) {
        _message = pTexts.statementsEmpty;

        return;
      }
      _message = null;
      _sources.add(vImport.lines);
      _skipped += vImport.skipped;
      _checked += vCheck?.checked ?? 0;
      _failed += vCheck?.failed ?? 0;
    });
  }

  Future<void> _add(DetectedSubscription pFound) async {
    await widget.items.save(itemFromDetected(pFound, widget.items.newId()));
    setState(() => _added.add(pFound.id));
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vLines = mergeStatements(_sources);

    return Scaffold(
      appBar: AppBar(title: Text(vTexts.statementsTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(vTexts.statementsIntro),
            const SizedBox(height: 12),
            FilledButton(
              key: const Key('statements-pick'),
              onPressed: () => _choose(vTexts, pAppend: false),
              child: Text(vTexts.statementsChoose),
            ),
            if (vLines.isNotEmpty) ...[
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('statements-append'),
                onPressed: () => _choose(vTexts, pAppend: true),
                child: Text(vTexts.statementsAddAnother),
              ),
            ],
            if (_message != null)
              Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!)),
            if (vLines.isNotEmpty)
              ...StatementsSections(
                lines: vLines,
                skipped: _skipped,
                checked: _checked,
                failed: _failed,
                items: widget.items,
                settings: widget.settings,
                added: _added,
                onAdd: _add,
                onChanged: () => setState(() {}),
              ).build(pContext, vTexts),
          ],
        ),
      ),
    );
  }
}
