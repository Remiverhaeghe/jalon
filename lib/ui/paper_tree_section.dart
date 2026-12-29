import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/paper_tree.dart';
import '../logic/papers.dart';
import 'paper_text.dart';
import 'plain_expansion.dart';

/// Les papiers d'une personne en arbre : catégorie, puis sorte, puis année. Tout reste ouvert tant
/// qu'il y a peu de papiers ; au-delà, chaque catégorie se déplie d'un geste.
class PaperTreeSection extends StatelessWidget {
  const PaperTreeSection({super.key, required this.papers, required this.tile});

  final List<Paper> papers;

  /// Dessine la ligne d'un papier (ses boutons d'ouverture, de lecture, de suppression).
  final Widget Function(Paper) tile;

  /// Nombre de papiers jusqu'auquel l'arbre s'affiche déplié.
  static const openLimit = 12;

  static IconData _icon(PaperCategory pCategory) => switch (pCategory) {
    PaperCategory.income => Icons.payments_outlined,
    PaperCategory.tax => Icons.account_balance_outlined,
    PaperCategory.bank => Icons.savings_outlined,
    PaperCategory.home => Icons.home_outlined,
    PaperCategory.savings => Icons.trending_up,
    PaperCategory.retirement => Icons.elderly_outlined,
    PaperCategory.identity => Icons.badge_outlined,
    PaperCategory.other => Icons.folder_outlined,
  };

  static String _name(AppLocalizations pTexts, PaperCategory pCategory) => switch (pCategory) {
    PaperCategory.income => pTexts.paperCategoryIncome,
    PaperCategory.tax => pTexts.paperCategoryTax,
    PaperCategory.bank => pTexts.paperCategoryBank,
    PaperCategory.home => pTexts.paperCategoryHome,
    PaperCategory.savings => pTexts.paperCategorySavings,
    PaperCategory.retirement => pTexts.paperCategoryRetirement,
    PaperCategory.identity => pTexts.paperCategoryIdentity,
    PaperCategory.other => pTexts.paperCategoryOther,
  };

  @override
  Widget build(BuildContext pContext) {
    final vTexts = AppLocalizations.of(pContext);
    final vTree = buildPaperTree(papers);
    final vOpen = papers.length <= openLimit;

    return Column(
      key: const Key('paper-tree'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final vCategory in vTree)
          PlainExpansion(
            tileKey: Key('tree-${vCategory.category.name}'),
            icon: _icon(vCategory.category),
            title: '${_name(vTexts, vCategory.category)} (${vCategory.count})',
            initiallyExpanded: vOpen,
            children: [
              for (final vKind in vCategory.kinds) ...[
                if (vCategory.kinds.length > 1)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 0, 0),
                    child: Text(
                      '${paperKindLabel(vTexts, vKind.kind)} (${vKind.count})',
                      key: Key('tree-kind-${vKind.kind.name}'),
                      style: Theme.of(pContext).textTheme.titleSmall,
                    ),
                  ),
                for (final vYear in vKind.years) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 0, 0),
                    child: Text(
                      '${vYear.year}',
                      key: Key('tree-year-${vKind.kind.name}-${vYear.year}'),
                      style: Theme.of(pContext).textTheme.labelMedium,
                    ),
                  ),
                  for (final vPaper in vYear.papers) tile(vPaper),
                ],
              ],
            ],
          ),
      ],
    );
  }
}
