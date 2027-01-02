/// L'arborescence des papiers d'une personne : une catégorie (revenus, impôts, logement,
/// placements…), puis la sorte de papier, puis l'année, le plus récent d'abord. Aucune donnée n'y est
/// ajoutée : c'est seulement le rangement de ce qui est déjà en main.
library;

import 'papers.dart';

enum PaperCategory { work, money, home, tax, identity, other }

/// La catégorie où se range une sorte de papier : le sujet de vie plutôt que la nature du papier.
PaperCategory paperCategory(PaperKind pKind) => switch (pKind) {
  PaperKind.payslip ||
  PaperKind.pensionStatement ||
  PaperKind.employmentContract => PaperCategory.work,
  PaperKind.bankStatement ||
  PaperKind.lifeInsurance ||
  PaperKind.investmentSheet ||
  PaperKind.loan ||
  PaperKind.savingsStatement => PaperCategory.money,
  PaperKind.rentReceipt ||
  PaperKind.energyBill ||
  PaperKind.phoneBill ||
  PaperKind.energyCheque ||
  PaperKind.carPaper ||
  PaperKind.carInsurance ||
  PaperKind.subscriptionContract ||
  PaperKind.insuranceCertificate => PaperCategory.home,
  PaperKind.taxNotice => PaperCategory.tax,
  PaperKind.identity => PaperCategory.identity,
  PaperKind.other => PaperCategory.other,
};

/// Un nom de fichier sûr : lettres, chiffres, espaces et « . _ - » seulement, sans espaces doubles.
String safeFileName(String pName) => pName
    .replaceAll(RegExp(r'[^\p{L}\p{N} ._-]', unicode: true), '')
    .replaceAll(RegExp(r' {2,}'), ' ')
    .trim();

class PaperYear {
  const PaperYear({required this.year, required this.papers});

  final int year;
  final List<Paper> papers;
}

class PaperKindBranch {
  const PaperKindBranch({required this.kind, required this.years});

  final PaperKind kind;
  final List<PaperYear> years;

  int get count => years.fold(0, (pSum, pOne) => pSum + pOne.papers.length);
}

class PaperCategoryBranch {
  const PaperCategoryBranch({required this.category, required this.kinds});

  final PaperCategory category;
  final List<PaperKindBranch> kinds;

  int get count => kinds.fold(0, (pSum, pOne) => pSum + pOne.count);
}

/// Range [pPapers] en arbre ; une catégorie, une sorte ou une année sans papier n'existe pas. Les
/// papiers d'une année vont du plus récent au plus ancien.
List<PaperCategoryBranch> buildPaperTree(Iterable<Paper> pPapers) {
  final vByKind = <PaperKind, List<Paper>>{};
  for (final vPaper in pPapers) {
    vByKind.putIfAbsent(vPaper.kind, () => []).add(vPaper);
  }
  final rTree = <PaperCategoryBranch>[];
  for (final vCategory in PaperCategory.values) {
    final vKinds = <PaperKindBranch>[];
    for (final vKind in PaperKind.values) {
      final vPapers = vByKind[vKind];
      if (paperCategory(vKind) != vCategory || vPapers == null) {
        continue;
      }
      final vByYear = <int, List<Paper>>{};
      for (final vPaper in vPapers) {
        vByYear.putIfAbsent(vPaper.period.year, () => []).add(vPaper);
      }
      vKinds.add(
        PaperKindBranch(
          kind: vKind,
          years: [
            for (final vYear in (vByYear.keys.toList()..sort((pA, pB) => pB - pA)))
              PaperYear(
                year: vYear,
                papers: [...vByYear[vYear]!]..sort((pA, pB) => pB.period.compareTo(pA.period)),
              ),
          ],
        ),
      );
    }
    if (vKinds.isNotEmpty) {
      rTree.add(PaperCategoryBranch(category: vCategory, kinds: vKinds));
    }
  }

  return rTree;
}
