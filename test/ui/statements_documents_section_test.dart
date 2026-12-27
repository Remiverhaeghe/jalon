import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:jalon/l10n/gen/app_localizations.dart';
import 'package:jalon/logic/statement.dart';
import 'package:jalon/storage/file_sharer.dart';
import 'package:jalon/ui/statements_documents_section.dart';

import '../support/localized.dart';

class _Sharer implements FileSharer {
  final names = <String>[];

  @override
  Future<void> shareBytes(String pName, Uint8List pBytes, {required String pMime}) async {
    names.add(pName);
  }

  @override
  Future<void> shareText(String pName, String pContent, {required String pMime}) async {}
}

StatementLine _line(int pMonth, int pDay, String pLabel, int pCents) =>
    StatementLine(date: DateTime(2026, pMonth, pDay), label: pLabel, cents: pCents);

List<StatementLine> _lines() => [
  for (var vMonth = 7; vMonth <= 12; vMonth++) ...[
    _line(vMonth, 1, 'VIR Salaire Test SA', 200000),
    _line(vMonth, 3, 'PRLV Loyer Test', -60000),
  ],
  _line(11, 5, 'PRLV Croix Rouge Don', -5000),
];

void main() {
  setUpAll(() => initializeDateFormatting('fr'));

  testWidgets('trois boutons ; sans relevé, rien', (pTester) async {
    final vSharer = _Sharer();
    await pTester.pumpWidget(
      localized(
        Scaffold(
          body: Builder(
            builder: (pContext) => Column(
              children: [
                statementsDocumentsSection(
                  pContext,
                  pLines: const [],
                  pRules: const {},
                  pSharer: vSharer,
                ),
                statementsDocumentsSection(
                  pContext,
                  pLines: _lines(),
                  pRules: const {},
                  pSharer: vSharer,
                ),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('doc-year')), findsOneWidget);
    expect(find.byKey(const Key('doc-tax')), findsOneWidget);
    expect(find.byKey(const Key('doc-loan')), findsOneWidget);

    for (final vKey in ['doc-year', 'doc-tax', 'doc-loan']) {
      await pTester.tap(find.byKey(Key(vKey)));
      await pTester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
    }

    expect(vSharer.names, [
      'jalon-bilan-2026.pdf',
      'jalon-impots-2026.pdf',
      'jalon-dossier-pret.pdf',
    ]);
  });

  testWidgets('les lignes des trois documents', (pTester) async {
    late AppLocalizations vTexts;
    await pTester.pumpWidget(
      localized(
        Builder(
          builder: (pContext) {
            vTexts = AppLocalizations.of(pContext);

            return const SizedBox();
          },
        ),
      ),
    );
    const vFr = Locale('fr');

    final vYear = yearReportLines(vTexts, vFr, _lines(), 2026, const {});
    expect(vYear.first, contains('6'));
    expect(vYear.any((pLine) => pLine.contains('Entrées')), isTrue);
    expect(yearReportLines(vTexts, vFr, _lines(), 2020, const {}), [vTexts.docEmpty]);

    final vTax = taxLines(vTexts, vFr, _lines(), 2026);
    expect(vTax.any((pLine) => pLine.contains('Croix Rouge')), isTrue);
    expect(vTax.any((pLine) => pLine.contains('7UF')), isTrue);
    expect(taxLines(vTexts, vFr, _lines(), 2020).first, vTexts.docTaxNone);

    final vLoan = loanLines(vTexts, vFr, _lines(), const {});
    expect(vLoan.any((pLine) => pLine.contains('Croix Rouge')), isFalse);
    expect(vLoan.any((pLine) => pLine.contains('Loyer')), isFalse);
    expect(vLoan.any((pLine) => pLine.contains('Charges fixes')), isTrue);
    expect(loanLines(vTexts, vFr, const [], const {}), [vTexts.docEmpty]);
  });
}
