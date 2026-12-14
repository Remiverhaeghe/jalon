import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/item.dart';
import '../logic/money.dart';
import '../logic/statement.dart';
import '../logic/statement_categories.dart';
import '../logic/statement_item.dart';
import '../logic/statement_pdf.dart';
import '../logic/statement_recurring.dart';
import '../state/items_controller.dart';
import '../storage/file_sharer.dart';
import '../storage/pdf_text.dart';

/// Analyse d'un relevé de compte (export CSV ou texte d'un relevé) : dépenses par famille et
/// paiements qui reviennent, à ajouter aux abonnements. Rien n'est enregistré, rien ne part.
class StatementsScreen extends StatefulWidget {
  const StatementsScreen({
    super.key,
    required this.items,
    this.pickFile = pickBytesFile,
    this.pdfReader = readPdfText,
  });

  final ItemsController items;

  /// Choix du fichier ; remplacé par un faux dans les tests.
  final BytesFilePicker pickFile;

  /// Extraction du texte d'un PDF ; remplacée par un faux dans les tests.
  final PdfTextReader pdfReader;

  @override
  State<StatementsScreen> createState() => _StatementsScreenState();
}

class _StatementsScreenState extends State<StatementsScreen> {
  StatementImport? _import;
  String? _message;
  final _added = <String>{};

  Future<void> _choose(AppLocalizations pTexts) async {
    final vBytes = await widget.pickFile();
    if (vBytes == null) {
      return;
    }
    final String vText;
    if (_isPdf(vBytes)) {
      try {
        vText = widget.pdfReader(vBytes);
      } on Object {
        setState(() {
          _import = null;
          _message = pTexts.statementsPdfFailed;
        });

        return;
      }
    } else {
      vText = utf8.decode(vBytes, allowMalformed: true);
    }
    final vImport = vText.contains('Débit EUROS')
        ? parseLayoutStatement(vText)
        : parseStatementCsv(vText);
    setState(() {
      _import = vImport;
      _added.clear();
      _message = vImport.lines.isEmpty ? pTexts.statementsEmpty : null;
    });
  }

  bool _isPdf(Uint8List pBytes) =>
      pBytes.length > 4 &&
      pBytes[0] == 0x25 &&
      pBytes[1] == 0x50 &&
      pBytes[2] == 0x44 &&
      pBytes[3] == 0x46;

  Future<void> _add(DetectedSubscription pFound) async {
    await widget.items.save(itemFromDetected(pFound, widget.items.newId()));
    setState(() => _added.add(pFound.key));
  }

  String _category(AppLocalizations pTexts, StatementCategory pCategory) => switch (pCategory) {
    StatementCategory.income => pTexts.statementsCatIncome,
    StatementCategory.housing => pTexts.statementsCatHousing,
    StatementCategory.bills => pTexts.statementsCatBills,
    StatementCategory.groceries => pTexts.statementsCatGroceries,
    StatementCategory.transport => pTexts.statementsCatTransport,
    StatementCategory.health => pTexts.statementsCatHealth,
    StatementCategory.leisure => pTexts.statementsCatLeisure,
    StatementCategory.shopping => pTexts.statementsCatShopping,
    StatementCategory.cash => pTexts.statementsCatCash,
    StatementCategory.savings => pTexts.statementsCatSavings,
    StatementCategory.fees => pTexts.statementsCatFees,
    StatementCategory.other => pTexts.statementsCatOther,
  };

  String _period(AppLocalizations pTexts, BillingPeriod pPeriod) => switch (pPeriod) {
    BillingPeriod.monthly => pTexts.periodMonthly,
    BillingPeriod.quarterly => pTexts.periodQuarterly,
    BillingPeriod.yearly => pTexts.periodYearly,
  };

  List<Widget> _result(BuildContext pContext, AppLocalizations pTexts, StatementImport pImport) {
    final vLanguage = Localizations.localeOf(pContext).languageCode;
    final vFormat = DateFormat.yMd(vLanguage);
    String money(int pCents) => formatMoney(pCents, pLanguage: vLanguage);
    final vDates = pImport.lines.map((pLine) => pLine.date).toList()..sort();
    final vSpent = spendingByCategory(pImport.lines);
    final vRows = vSpent.entries.toList()..sort((pA, pB) => pB.value.compareTo(pA.value));
    final vTotalSpent = vSpent.values.fold(0, (pSum, pValue) => pSum + pValue);
    final vFound = detectSubscriptions(pImport.lines);

    return [
      Text(
        pTexts.statementsSummary(
          pImport.lines.length,
          pImport.skipped,
          vFormat.format(vDates.first),
          vFormat.format(vDates.last),
        ),
      ),
      const SizedBox(height: 8),
      Text(pTexts.statementsIncome(money(incomeCents(pImport.lines)))),
      Text(pTexts.statementsSpent(money(vTotalSpent))),
      const SizedBox(height: 16),
      Text(pTexts.statementsByCategory, style: Theme.of(pContext).textTheme.titleMedium),
      for (final vRow in vRows)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('${_category(pTexts, vRow.key)} · ${money(vRow.value)}'),
              LinearProgressIndicator(value: vTotalSpent == 0 ? 0 : vRow.value / vTotalSpent),
            ],
          ),
        ),
      const SizedBox(height: 16),
      Text(pTexts.statementsRecurring, style: Theme.of(pContext).textTheme.titleMedium),
      if (vFound.isEmpty) Text(pTexts.statementsRecurringNone),
      if (vFound.isNotEmpty)
        Text(pTexts.statementsRecurringTotal(money(subscriptionsYearlyCents(vFound)))),
      for (final vSub in vFound) _subscription(pTexts, vSub, money, vFormat),
    ];
  }

  Widget _subscription(
    AppLocalizations pTexts,
    DetectedSubscription pSub,
    String Function(int) pMoney,
    DateFormat pFormat,
  ) {
    final vTracked = isTracked(pSub, widget.items.items);
    final vAdded = _added.contains(pSub.key);
    final vBefore = pSub.previousCents;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(nameFromKey(pSub.key)),
      subtitle: Text(
        '${pTexts.statementsRecurringRow(pMoney(pSub.cents), _period(pTexts, pSub.period), pFormat.format(pSub.next))}'
        '${vBefore == null ? '' : '\n${pTexts.statementsRecurringBefore(pMoney(vBefore))}'}',
      ),
      trailing: vTracked || vAdded
          ? Text(vAdded ? pTexts.statementsAdded : pTexts.statementsTracked)
          : TextButton(
              key: Key('add-${pSub.key}'),
              onPressed: () => _add(pSub),
              child: Text(pTexts.statementsAdd),
            ),
    );
  }

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vImport = _import;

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
              onPressed: () => _choose(vTexts),
              child: Text(vTexts.statementsChoose),
            ),
            if (_message != null)
              Padding(padding: const EdgeInsets.only(top: 12), child: Text(_message!)),
            if (vImport != null && vImport.lines.isNotEmpty) ...[
              const SizedBox(height: 16),
              ..._result(pContext, vTexts, vImport),
            ],
          ],
        ),
      ),
    );
  }
}
