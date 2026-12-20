import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/paper_banks.dart';
import '../logic/papers.dart';
import '../state/items_controller.dart';
import '../state/papers_controller.dart';

/// Carte de l'accueil : mois de relevé qui manquent, par banque et compte reconnus (trois comptes
/// au plus). Absente quand rien ne manque.
class MissingStatementsCard extends StatelessWidget {
  const MissingStatementsCard({super.key, required this.papers, required this.items});

  final PapersController papers;
  final ItemsController items;

  @override
  Widget build(BuildContext pContext) => ListenableBuilder(
    listenable: papers,
    builder: (pBuilder, _) {
      final vStatements = <Paper>[
        for (final vFolder in papers.foldersOfView(items.view))
          ...papers.papersFor(vFolder.id).where((pPaper) => pPaper.kind == PaperKind.bankStatement),
      ];
      final vMissing = missingByAccount(vStatements, papers.now);
      if (vMissing.isEmpty) {
        return const SizedBox.shrink();
      }
      final vTexts = AppLocalizations.of(pContext);
      final vMonth = DateFormat.yMMM(Localizations.localeOf(pContext).toString());

      return Card(
        key: const Key('home-missing-statements'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(vTexts.missingStatementsTitle, style: Theme.of(pContext).textTheme.titleSmall),
              const SizedBox(height: 8),
              for (final vEntry in vMissing.take(3))
                Text(
                  vTexts.missingStatementsLine(
                    vEntry.account.isEmpty
                        ? vEntry.bank.label
                        : '${vEntry.bank.label} · ${vEntry.account}',
                    vEntry.months.reversed.take(3).toList().reversed.map(vMonth.format).join(', '),
                  ),
                  key: Key('missing-${vEntry.bank.id}-${vEntry.account}'),
                ),
            ],
          ),
        ),
      );
    },
  );
}
