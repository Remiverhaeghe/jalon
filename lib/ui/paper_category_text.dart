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

/// Le nom du fichier d'un papier quand il part au PC : « Quittance de loyer 2026-04.pdf ». Le nom
/// rangé sur le téléphone ne dit rien du papier ; celui-ci le dit, et les sous-dossiers disent le reste.
String paperFileName(AppLocalizations pTexts, Paper pPaper) {
  final vMonth = pPaper.period.month.toString().padLeft(2, '0');
  final vWhen = pPaper.kind.cadence == PaperCadence.monthly
      ? '${pPaper.period.year}-$vMonth'
      : '${pPaper.period.year}';
  final vProof = pPaper.proof ?? '';
  final vDot = vProof.lastIndexOf('.');
  final vExtension = vDot < 0 ? 'pdf' : vProof.substring(vDot + 1).toLowerCase();

  return '${safeFileName('${paperKindLabel(pTexts, pPaper.kind)} $vWhen')}.$vExtension';
}

/// Les sous-dossiers d'un papier sur le PC : le sujet, la sorte, puis l'année pour ce qui revient
/// chaque mois. « Travail / Bulletin de paie / 2026 ».
List<String> paperFolders(AppLocalizations pTexts, Paper pPaper) => [
  safeFileName(paperCategoryName(pTexts, paperCategory(pPaper.kind))),
  safeFileName(paperKindLabel(pTexts, pPaper.kind)),
  if (pPaper.kind.cadence == PaperCadence.monthly) '${pPaper.period.year}',
];
