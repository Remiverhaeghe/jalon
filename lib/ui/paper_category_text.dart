import 'package:flutter/material.dart';

import '../l10n/gen/app_localizations.dart';
import '../logic/paper_tree.dart';
import '../logic/papers.dart';
import 'paper_text.dart';

IconData paperCategoryIcon(PaperCategory pCategory) => switch (pCategory) {
  PaperCategory.work => Icons.work_outline,
  PaperCategory.money => Icons.account_balance_wallet_outlined,
  PaperCategory.home => Icons.home_outlined,
  PaperCategory.tax => Icons.account_balance_outlined,
  PaperCategory.identity => Icons.badge_outlined,
  PaperCategory.other => Icons.folder_outlined,
};

String paperCategoryName(AppLocalizations pTexts, PaperCategory pCategory) => switch (pCategory) {
  PaperCategory.work => pTexts.paperCategoryWork,
  PaperCategory.money => pTexts.paperCategoryMoney,
  PaperCategory.home => pTexts.paperCategoryHome,
  PaperCategory.tax => pTexts.paperCategoryTax,
  PaperCategory.identity => pTexts.paperCategoryIdentity,
  PaperCategory.other => pTexts.paperCategoryOther,
};

/// Le nom du fichier d'un papier quand il part au PC : « Maison - Quittance de loyer 2026-04.pdf ».
/// Le nom rangé sur le téléphone ne dit rien du papier ; celui-ci le dit, sans rien d'autre.
String paperFileName(AppLocalizations pTexts, Paper pPaper) {
  final vMonth = pPaper.period.month.toString().padLeft(2, '0');
  final vWhen = pPaper.kind.cadence == PaperCadence.monthly
      ? '${pPaper.period.year}-$vMonth'
      : '${pPaper.period.year}';
  final vProof = pPaper.proof ?? '';
  final vDot = vProof.lastIndexOf('.');
  final vExtension = vDot < 0 ? 'pdf' : vProof.substring(vDot + 1).toLowerCase();

  final vStem = safeFileName(
    '${paperCategoryName(pTexts, paperCategory(pPaper.kind))} - '
    '${paperKindLabel(pTexts, pPaper.kind)} $vWhen',
  );

  return '$vStem.$vExtension';
}
